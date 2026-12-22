# Closes the display, deletes the poster image cache, then reopens the display.
# Started by the server when you press "Clear poster cache and restart display" in settings.
# It only touches the browser cache folders inside the "profile" folder, never your settings, uploads or badges.
param([int]$Mb=150,[switch]$NoCap,[switch]$ArgOnly)
$root=Split-Path -Parent $MyInvocation.MyCommand.Path
if($ArgOnly){
  # Used by Start-PosterDisplay.bat: prints the Edge cache-limit option from settings.json (nothing if the limit is turned off).
  try{
    $s=Get-Content -Raw -LiteralPath "$root\settings.json" -ErrorAction Stop | ConvertFrom-Json
    if($s.cacheCap -ne $false){ $m=[int]$s.cacheMb; if($m -lt 20){$m=150}; Write-Output ('--disk-cache-size=' + ([int64]$m * 1048576)) }
  }catch{ Write-Output '--disk-cache-size=157286400' }
  exit
}
Start-Sleep -Milliseconds 800
Get-CimInstance Win32_Process -Filter "Name='msedge.exe'" | Where-Object { $_.CommandLine -like "*$root\profile*" } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
Start-Sleep -Seconds 3
foreach($d in 'Default\Cache','Default\Code Cache','Default\GPUCache','Default\Service Worker\CacheStorage','GrShaderCache','ShaderCache'){
  $p=Join-Path "$root\profile" $d
  if(Test-Path -LiteralPath $p){ Get-ChildItem -LiteralPath $p -Force -ErrorAction SilentlyContinue | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue }
}
$a=@('--kiosk','http://localhost:8787/','--edge-kiosk-type=fullscreen','--no-first-run',"--user-data-dir=`"$root\profile`"")
if(-not $NoCap){ $a += ('--disk-cache-size=' + ([int64]$Mb * 1048576)) }
Start-Process msedge.exe -ArgumentList $a
