# Tiny local web server: serves the display, the phone control panel, and handles power commands.
$root=$PSScriptRoot;$port=8787
$pin='';if(Test-Path "$root\pin.txt"){$pin=((Get-Content "$root\pin.txt" -Raw)+'').Trim()}
$settings='{}';if(Test-Path "$root\settings.json"){$settings=[IO.File]::ReadAllText("$root\settings.json")}
foreach($d in 'Single','Rotate'){try{[void](New-Item -ItemType Directory -Force "$root\custom\$d")}catch{}}
$imgExt='^\.(png|jpe?g|gif|webp|bmp)$'
function SafeName($n){$n=[IO.Path]::GetFileName([string]$n);$n=($n -replace '[^\w\.\- \(\)]','_').Trim().TrimStart('.');if($n.Length -gt 120){$n=$n.Substring($n.Length-120)};$n}
if(-not $settings.TrimStart().StartsWith('{')){$settings='{}'}
function Log($m){try{Add-Content "$root\server.log" ("{0} {1}" -f (Get-Date -Format s),$m)}catch{}}
function KillEdge{Get-CimInstance Win32_Process -Filter "Name='msedge.exe'"|Where-Object{$_.CommandLine -like "*$root\profile*"}|ForEach-Object{Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue}}
$quit=$false;Log "started, folder $root"
$state='{}';$cmds=New-Object System.Collections.ArrayList;$ver=0

# ---------- Sonos (local network, no account needed) ----------
$roomCache=@{}
function J($t){(([string]$t) -replace '\\','\\' -replace '"','\"' -replace '[\x00-\x1f]',' ')}
function Dec($t){[Net.WebUtility]::HtmlDecode([string]$t)}
function Tag($x,$n){$m=[regex]::Match([string]$x,'<'+$n+'(?:\s[^>]*)?>(.*?)</'+$n+'>','Singleline');if($m.Success){$m.Groups[1].Value}else{''}}
function Secs($t){$p=([string]$t).Split(':');if($p.Count -ne 3){return 0};$a=0.0;if(-not [double]::TryParse($p[2],[ref]$a)){return 0};[int]$p[0]*3600+[int]$p[1]*60+[math]::Floor($a)}
function Soap($ip,$ctl,$svc,$act,$inner){
  $xml='<?xml version="1.0"?><s:Envelope xmlns:s="http://schemas.xmlsoap.org/soap/envelope/" s:encodingStyle="http://schemas.xmlsoap.org/soap/encoding/"><s:Body><u:'+$act+' xmlns:u="urn:schemas-upnp-org:service:'+$svc+':1">'+$inner+'</u:'+$act+'></s:Body></s:Envelope>'
  $rq=[Net.HttpWebRequest]::Create("http://${ip}:1400$ctl");$rq.Method='POST';$rq.Timeout=2500;$rq.ReadWriteTimeout=2500
  $rq.ContentType='text/xml; charset="utf-8"';$rq.Headers.Add('SOAPACTION','"urn:schemas-upnp-org:service:'+$svc+':1#'+$act+'"')
  $b=[Text.Encoding]::UTF8.GetBytes($xml);$rq.ContentLength=$b.Length
  $st=$rq.GetRequestStream();$st.Write($b,0,$b.Length);$st.Close()
  $rp=$rq.GetResponse();$sr=New-Object IO.StreamReader($rp.GetResponseStream(),[Text.Encoding]::UTF8);$t=$sr.ReadToEnd();$sr.Close();$rp.Close();$t}
function Get-Members($ip){
  $z=Soap $ip '/ZoneGroupTopology/Control' 'ZoneGroupTopology' 'GetZoneGroupState' ''
  $d=Dec (Dec (Tag $z 'ZoneGroupState'))
  $o=@()
  foreach($m in [regex]::Matches($d,'<ZoneGroupMember\s[^>]*>')){
    $t=$m.Value
    if($t -match 'Invisible="1"'){continue}
    $u=[regex]::Match($t,'UUID="([^"]+)"').Groups[1].Value
    $loc=[regex]::Match($t,'Location="http://([\d\.]+):').Groups[1].Value
    $n=Dec ([regex]::Match($t,'ZoneName="([^"]*)"').Groups[1].Value)
    if($loc){$o+=,@($u,$loc,$n)}}
  ,$o}
function Get-Rooms($ip){
  $parts=@();foreach($m in (Get-Members $ip)){$parts+='{"room":"'+(J $m[2])+'","ip":"'+$m[1]+'"}'}
  '['+($parts -join ',')+']'}
function Find-Sonos{
  $u=New-Object Net.Sockets.UdpClient;$u.Client.ReceiveTimeout=1000
  $q="M-SEARCH * HTTP/1.1`r`nHOST: 239.255.255.250:1900`r`nMAN: `"ssdp:discover`"`r`nMX: 1`r`nST: urn:schemas-upnp-org:device:ZonePlayer:1`r`n`r`n"
  $b=[Text.Encoding]::ASCII.GetBytes($q);$ep=New-Object Net.IPEndPoint([Net.IPAddress]::Parse('239.255.255.250'),1900)
  [void]$u.Send($b,$b.Length,$ep);[void]$u.Send($b,$b.Length,$ep)
  $ips=@();$end=(Get-Date).AddSeconds(3)
  while((Get-Date) -lt $end){try{$r=New-Object Net.IPEndPoint([Net.IPAddress]::Any,0);[void]$u.Receive([ref]$r);$a=$r.Address.ToString();if($ips -notcontains $a){$ips+=$a}}catch{}}
  $u.Close()
  foreach($a in $ips){try{$r=Get-Rooms $a;if($r -ne '[]'){return $r}}catch{}}
  '[]'}
function Get-Sonos($ip,$raw=$false){
  $ti=Soap $ip '/MediaRenderer/AVTransport/Control' 'AVTransport' 'GetTransportInfo' '<InstanceID>0</InstanceID>'
  $state=Tag $ti 'CurrentTransportState';if($state -eq 'PAUSED_PLAYBACK'){$state='PAUSED'}
  $pi=Soap $ip '/MediaRenderer/AVTransport/Control' 'AVTransport' 'GetPositionInfo' '<InstanceID>0</InstanceID>'
  $uri=Dec (Tag $pi 'TrackURI')
  if($uri -match '^x-rincon:(RINCON_\w+)'){
    $uid=$Matches[1]
    foreach($m in (Get-Members $ip)){if($m[0] -eq $uid -and $m[1] -ne $ip){return (Get-Sonos $m[1] $raw)}}}
  if(-not $roomCache.ContainsKey($ip)){
    try{$za=Soap $ip '/DeviceProperties/Control' 'DeviceProperties' 'GetZoneAttributes' '';$roomCache[$ip]=Dec (Tag $za 'CurrentZoneName')}catch{$roomCache[$ip]=''}}
  $kind='track'
  if(-not $uri){$kind='none'}
  elseif($uri -match '^x-sonos-htastream'){$kind='tv'}
  elseif($uri -match '^x-rincon-stream'){$kind='linein'}
  elseif($uri -match '^(x-sonosapi-stream|x-sonosapi-radio|x-rincon-mp3radio|aac:|hls-radio)'){$kind='radio'}
  $meta=Dec (Tag $pi 'TrackMetaData')
  $title=Dec (Tag $meta 'dc:title');$artist=Dec (Tag $meta 'dc:creator');$album=Dec (Tag $meta 'upnp:album')
  $art=Dec (Tag $meta 'upnp:albumArtURI')
  if($art -and $art.StartsWith('/')){$art="http://${ip}:1400$art"}
  if(-not $art -and $uri -and $kind -in 'radio','track'){$art="http://${ip}:1400/getaa?s=1&u="+[Uri]::EscapeDataString($uri)}
  $sc=Dec (Tag $meta 'r:streamContent')
  if($kind -eq 'track' -and $uri -match '^x-sonosapi-'){$kind='radio'}
  if($kind -eq 'radio'){
    if($sc -and $sc -notmatch 'TYPE=\w+\|'){$artist=$title;$title=$sc}
    elseif($sc -match 'TITLE '){}
    elseif($artist){}
    else{$artist='';$album=$title;$title=''}}
  foreach($src in @($sc,$title)){
    if($src -match 'TYPE=\w+\|'){
      $t2=[regex]::Match($src,'TITLE ([^|]*)').Groups[1].Value.Trim()
      $a2=[regex]::Match($src,'ARTIST ([^|]*)').Groups[1].Value.Trim()
      $b2=[regex]::Match($src,'ALBUM ([^|]*)').Groups[1].Value.Trim()
      if($t2){$title=$t2;$artist=$a2;if($b2){$album=$b2}}
      break}}
  if($raw){return '{"uri":"'+(J $uri)+'","art":"'+(J $art)+'","meta":"'+(J $meta)+'","stream":"'+(J $sc)+'"}'}
  if($kind -in 'tv','linein','none'){$title='';$artist='';$album='';$art=''}
  $dur=Secs (Tag $pi 'TrackDuration');$pos=Secs (Tag $pi 'RelTime')
  if($kind -eq 'radio' -and $artist -and $dur -gt 0){$kind='track'}
  '{"state":"'+$state+'","kind":"'+$kind+'","title":"'+(J $title)+'","artist":"'+(J $artist)+'","album":"'+(J $album)+'","art":"'+(J $art)+'","pos":'+$pos+',"dur":'+$dur+',"room":"'+(J $roomCache[$ip])+'"}'}
$l=New-Object System.Net.HttpListener
$l.Prefixes.Add("http://+:$port/")
try{$l.Start()}catch{
  $l=New-Object System.Net.HttpListener;$l.Prefixes.Add("http://localhost:$port/");$l.Start()
  Write-Host 'Phone access is OFF. Run Setup-Remote.bat once as administrator.'}
while($l.IsListening){
  $ctx=$l.GetContext();$req=$ctx.Request;$res=$ctx.Response
  $code=200;$type='application/json';$out='{}';$bin=$null;$cc='no-store'
  try{
    $path=$req.Url.AbsolutePath
    $local=[System.Net.IPAddress]::IsLoopback($req.RemoteEndPoint.Address)
    $body='';$raw=$null
    if($req.HasEntityBody){
      if($path -eq '/api/custom/upload'){
        if($req.ContentLength64 -gt 41943040){throw 'upload too large'}
        $ms=New-Object IO.MemoryStream;$req.InputStream.CopyTo($ms);$raw=$ms.ToArray();$ms.Dispose()
      }else{$sr=New-Object IO.StreamReader($req.InputStream,[Text.Encoding]::UTF8);$body=$sr.ReadToEnd();$sr.Close()}
    }
    if($path -eq '/' -or $path -eq '/index.html' -or $path -eq '/remote'){
      $type='text/html; charset=utf-8';$out=[IO.File]::ReadAllText("$root\index.html")
    }elseif($path.StartsWith('/badges/')){
      $rel=[Uri]::UnescapeDataString($path.Substring(8)) -replace '/','\'
      $full=$null;try{$full=[IO.Path]::GetFullPath((Join-Path "$root\images\badges" $rel))}catch{}
      $ext=if($full){[IO.Path]::GetExtension($full).ToLower()}else{''}
      $mt=@{'.png'='image/png';'.jpg'='image/jpeg';'.jpeg'='image/jpeg';'.gif'='image/gif';'.webp'='image/webp';'.svg'='image/svg+xml'}[$ext]
      if($full -and $mt -and $full.StartsWith("$root\images\badges\",[StringComparison]::OrdinalIgnoreCase) -and (Test-Path -LiteralPath $full -PathType Leaf)){
        $type=$mt;$bin=[IO.File]::ReadAllBytes($full);$cc='public, max-age=3600'
      }else{$code=404}
    }elseif($path.StartsWith('/custom/')){
      $rel=[Uri]::UnescapeDataString($path.Substring(8)) -replace '/','\'
      $full=$null;try{$full=[IO.Path]::GetFullPath((Join-Path "$root\custom" $rel))}catch{}
      $ext=if($full){[IO.Path]::GetExtension($full).ToLower()}else{''}
      $mt=@{'.png'='image/png';'.jpg'='image/jpeg';'.jpeg'='image/jpeg';'.gif'='image/gif';'.webp'='image/webp';'.bmp'='image/bmp'}[$ext]
      if($full -and $mt -and $full.StartsWith("$root\custom\",[StringComparison]::OrdinalIgnoreCase) -and (Test-Path -LiteralPath $full -PathType Leaf)){
        $type=$mt;$bin=[IO.File]::ReadAllBytes($full);$cc='no-cache'
      }else{$code=404}
    }elseif($path.StartsWith('/api/')){
      if($pin -and -not $local -and $req.Headers['X-Pin'] -ne $pin){$code=401;$out='{"error":"pin"}'}
      else{
        switch($path){
          '/api/settings'{
            if($req.HttpMethod -eq 'POST'){
              if($body.TrimStart().StartsWith('{')){
                try{[IO.File]::WriteAllText("$root\settings.json",$body);$settings=$body;$ver++;$out="{`"ok`":1,`"ver`":$ver}"}
                catch{$code=500;Log "save failed: $($_.Exception.Message)";$out='{"ok":0,"err":"'+($_.Exception.Message -replace '[\\"]','')+'"}'}
              }else{$code=400;$out='{"ok":0,"err":"bad data"}'}}
            else{$out="{`"ver`":$ver,`"s`":$settings}"}}
          '/api/poll'{$list=(@($cmds) -join ',');$out="{`"ver`":$ver,`"cmds`":[$list]}";$cmds.Clear()}
          '/api/state'{if($req.HttpMethod -eq 'POST'){$state=$body;$out='{"ok":1}'}else{$out=$state}}
          '/api/sonos'{
            $ip=[string]$req.QueryString['ip']
            if($ip -notmatch '^\d{1,3}(\.\d{1,3}){3}$'){$code=400;$out='{"error":"Enter the Sonos IP address in Settings"}'}
            else{try{$out=Get-Sonos $ip ($req.QueryString['raw'] -eq '1')}catch{$out='{"error":"'+(J ('Sonos did not answer at '+$ip))+'"}'}}}
          '/api/sonos/rooms'{
            $ip=[string]$req.QueryString['ip']
            if($ip -notmatch '^\d{1,3}(\.\d{1,3}){3}$'){$out='[]'}
            else{try{$out=Get-Rooms $ip}catch{$out='{"error":"Sonos did not answer at '+$ip+'"}'}}}
          '/api/art'{
            $u=[string]$req.QueryString['u']
            if($u -notmatch '^https?://'){$code=400;$out='{}'}
            else{try{$rq=[Net.HttpWebRequest]::Create($u);$rq.Timeout=4000;$rq.ReadWriteTimeout=4000;$rp=$rq.GetResponse();$ms=New-Object IO.MemoryStream;$rp.GetResponseStream().CopyTo($ms);$type=$rp.ContentType;$rp.Close();$bin=$ms.ToArray()}catch{$code=502;$out='{}'}}}
          '/api/lyrics'{
            $u=[string]$req.QueryString['u']
            if($u -notmatch '^https://lrclib\.net/api/'){$code=400;$out='{}'}
            else{try{$rq=[Net.HttpWebRequest]::Create($u);$rq.Timeout=7000;$rq.ReadWriteTimeout=7000;$rq.UserAgent='PosterDisplay/1.0';$rp=$rq.GetResponse();$sr=New-Object IO.StreamReader($rp.GetResponseStream(),[Text.Encoding]::UTF8);$out=$sr.ReadToEnd();$sr.Close();$rp.Close()}catch{$code=404;$out='{}'}}}
          '/api/badges'{
            $o=@{};$bd="$root\images\badges"
            if(Test-Path $bd){
              foreach($d in @(Get-Item $bd)+@(Get-ChildItem $bd -Directory -Recurse -ErrorAction SilentlyContinue)){
                if($d.FullName -ieq $bd){continue}
                $k=$d.FullName.Substring($bd.Length+1).Replace('\','/').ToLower()
                if($k -match '(^|/)old$'){continue}
                $f=@(Get-ChildItem $d.FullName -File -ErrorAction SilentlyContinue|Where-Object{$_.Extension -match '^\.(png|jpe?g|gif|webp|svg)$'}|ForEach-Object{$_.Name})
                if($f.Count){$o[$k]=$f}
              }}
            $out=($o|ConvertTo-Json -Compress -Depth 4);if(-not $out){$out='{}'}}
          '/api/custom'{
            $o=@{single=@();rotate=@()}
            foreach($d in 'Single','Rotate'){
              $f=@(Get-ChildItem "$root\custom\$d" -File -ErrorAction SilentlyContinue|Where-Object{$_.Extension -match $imgExt}|Sort-Object Name|ForEach-Object{$_.Name})
              $o[$d.ToLower()]=$f}
            $out=($o|ConvertTo-Json -Compress -Depth 4)}
          '/api/custom/upload'{
            $d=[string]$req.QueryString['f'];$n=SafeName ($req.QueryString['n'])
            if(($d -ne 'Single' -and $d -ne 'Rotate') -or -not $raw -or -not $n -or ([IO.Path]::GetExtension($n).ToLower() -notmatch $imgExt)){$code=400;$out='{"error":"bad upload"}'}
            else{
              $dest="$root\custom\$d\$n"
              if(Test-Path -LiteralPath $dest){$n=[IO.Path]::GetFileNameWithoutExtension($n)+'-'+(Get-Date -Format 'yyyyMMdd-HHmmss')+[IO.Path]::GetExtension($n);$dest="$root\custom\$d\$n"}
              [IO.File]::WriteAllBytes($dest,$raw)
              $out=(@{ok=1;name=$n}|ConvertTo-Json -Compress)}}
          '/api/custom/delete'{
            $j=$body|ConvertFrom-Json;$d=[string]$j.f;$n=SafeName ($j.n)
            if(($d -eq 'Single' -or $d -eq 'Rotate') -and $n -and [IO.Path]::GetExtension($n).ToLower() -match $imgExt -and (Test-Path -LiteralPath "$root\custom\$d\$n")){Remove-Item -LiteralPath "$root\custom\$d\$n" -Force;$out='{"ok":1}'}
            else{$code=400;$out='{"error":"not found"}'}}
          '/api/sonos/find'{try{$out=Find-Sonos}catch{$out='[]'}}
          '/api/cmd'{
            $c=($body|ConvertFrom-Json).c
            switch($c){
              'shutdown'{Start-Process shutdown.exe -ArgumentList '/s','/t','10' -WindowStyle Hidden}
              'restart'{Start-Process shutdown.exe -ArgumentList '/r','/t','10' -WindowStyle Hidden}
              'closedisplay'{KillEdge}
              'clearcache'{$st=$null;try{$st=$settings|ConvertFrom-Json}catch{};$mb=150;if($st -and $st.cacheMb){$mb=[int]$st.cacheMb};if($mb -lt 20){$mb=150};$al=@('-NoProfile','-ExecutionPolicy','Bypass','-WindowStyle','Hidden','-File',"$root\Clear-Cache.ps1",'-Mb',"$mb");if($st -and $st.cacheCap -eq $false){$al+='-NoCap'};Start-Process powershell.exe -ArgumentList $al -WindowStyle Hidden}
              'quit'{KillEdge;$quit=$true}
              'cancel'{Start-Process shutdown.exe -ArgumentList '/a' -WindowStyle Hidden}
              {$_ -in 'next','prev','pause','reload','hold','show','release','view'}{if($cmds.Count -gt 50){$cmds.RemoveAt(0)};[void]$cmds.Add($body.Trim())}
            }
            $out='{"ok":1}'}
        }
      }
    }else{$code=404}
  }catch{$code=500;Log "error: $($_.Exception.Message)";$out='{"error":"server"}'}
  if($bin){$bytes=$bin}else{$bytes=[Text.Encoding]::UTF8.GetBytes($out)}
  try{$res.StatusCode=$code;$res.ContentType=$type;$res.Headers.Add('Cache-Control',$cc);$res.ContentLength64=$bytes.Length;$res.OutputStream.Write($bytes,0,$bytes.Length)}catch{}
  try{$res.Close()}catch{}
  if($quit){$l.Stop();exit}
}
