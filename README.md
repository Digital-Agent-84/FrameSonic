# FrameSonic

*Your home cinema wall.*

![FrameSonic](images/FrameSonicheader2.png)

FrameSonic turns a TV into a digital poster display for your movie collection. It's open source that runs on a Windows PC, and displays posters of your media ( along with the year, runtime, rating, critic scores and tagline). Posters are shown from your personal Plex collection or from TMDB (available with a free API key). When Plex starts playing media from your collection, it displays the current playing poster along with a runtime display. If you have a Sonos speaker solution, music playing will shows the album art and synced lyrics of the track.

Highly tweakable with many settings and runs locally. 

## What it does

- **Posters:** a slideshow from your Plex library or from TMDB
- **Now Playing:** switches to media that is playing on Plex, with a progress bar and optional screen dimming
- **Sonos:** album art, song and artist, a recently played list, and lyrics in time with the song when they can be found
- **Custom Images:** your own picture or slideshow
- **Auto mode:** shows Sonos album artwork when playing, back to posters when no music is playing
- Upload your own custom header images, including animated GIFs
- Mobile Settings: Control FrameSonic and change settings from your phone
<br>
<p align="center">
  <img src="images/FrameSonicmovies.png" alt="FrameSonic header options" width="100%">
  <br>
  <sub>Choose from a variety of header images or upload your own, animated GIFs supported!</sub>
<br>
<br>
<p align="center">
  <img src="images/FrameSonicmusic.png" alt="FrameSonic music screens" width="100%">
  <br>
  <sub>Different views for music that is playing through Sonos</sub>
<br>
<br>

## What you need

- Windows 10 or later with Microsoft Edge
- A TV or monitor, ideally in portrait
- A Plex server and your PLEX token [How to find your PLEX token](https://support.plex.tv/articles/204059436-finding-an-authentication-token-x-plex-token/), or a free [TMDB](https://www.themoviedb.org/) API key
- Optional: Sonos speakers on the same network

## Getting started

1. **Download these 5 files** and put them together in one folder:

    - **`server.ps1`**: the small PowerShell web server that talks to Plex, TMDB and Sonos, saves your settings, and takes commands from the phone remote.
    - **`index.html`**: the display itself, which draws the posters, footer, lyrics and Now Playing screen on your TV.
    - **`Start-PosterDisplay.bat`**: starts the server and opens Edge in fullscreen kiosk mode. This is the file you add to your Windows startup folder.
    - **`Setup-Remote.bat`**: one-time setup that lets your phone reach the admin page over your network, so you can use `/remote` **(optional)**.
    - **`Clear-Cache.ps1`**: empties Edge's saved poster cache and sets the cache size limit that the startup script uses.

<p align="center">
  <img src="images/files.jpg" alt="file setup" width="100%">
  <br>
  <sub>File structure</sub>
  <br>
  <br>
</p>

2. Download **`images.zip`**, unzip it and place the images folder with the above 5 files.

    - This folder contains sample header images, along with the badges folder that contains the image files for audio/video codec, MPAA ratings, surround sound mode etc..
  

<p align="center">
  <img src="images/files2.jpg" alt="image folder downloaded" width="100%">
  <br>
  <sub>File structure with image folder added in</sub>
  <br>
  <br>
</p>

3. Double-click `Start-PosterDisplay.bat`. The display will launch in Edge in full screen.
4. Press **S** on your keyboard (or click the top-left corner) to open settings, then go to **App Connections** and enter:

    - **Plex**: your server's IP address and your [Plex token](https://support.plex.tv/articles/204059436-finding-an-authentication-token-x-plex-token/)
    - **TMDB** *(optional, instead of or alongside Plex)*: your [TMDB](https://www.themoviedb.org/) API key available under your Profile in the API tab. 

    Once connected, the **Status** tab shows a green dot. To confirm your posters load, open **Backup & tools** and click **Test Connection**.
5. Optional: add a shortcut to `Start-PosterDisplay.bat` to your Windows startup folder (`shell:startup`) so it automatically runs at PC logon.

<p align="center">
  <img src="images/FrameSonicsettings.png" alt="FrameSonic settings" width="100%">
  <br>
  <sub>Settings menu - opened by pressing 's' on your keyboard</sub>
</p>

### Phone control

Right-click `Setup-Remote.bat`, choose **Run as administrator**, and pick a PIN. It prints an address like `http://192.168.1.50:8787/remote` to open on your phone. This opens the port on your home network, so set a PIN.

<p align="center">
  <img src="images/FrameSonicmobilesettings.png" alt="FrameSonic mobile settings" width="100%">
  <br>
  <sub>Cell phone settings page</sub>
</p>

### Badges and custom pictures

- Badge images are shown for: `AspectRatio`, `Audio`, `MPAA Rating`, `Resolution`, `Source` and `videocodec`.
- Put your own pictures in `custom\Single` (static) or `custom\Rotate` (slideshow), or upload them from the settings page.

The custom image folders are created for you when the server starts. 

<p align="center">
  <img src="images/FrameSonicfooter.png" alt="FrameSonic footer" width="100%">
  <br>
  <sub>Customizable footer badges</sub>
</p>

### Future Features

Trailers: a trailer button added to the mobile settings page that will have an overlay popup to play the trailer for the poster being displayed

## Privacy

Everything runs on your own PC. Your Plex and TMDB keys stay in `settings.json`, which is plain text, so don't share it. The app only talks to your Plex server, TMDB, and a lyrics service ([LRCLIB](https://lrclib.net/)) while music is playing. It also loads fonts from Google Fonts and looks up song lengths for radio on Apple's iTunes search.

## Credits and notices

- This product uses the TMDB API but is not endorsed or certified by TMDB.
- Lyrics come from the community-run LRCLIB service.
- FrameSonic is not affiliated with Plex, Sonos or TMDB. Those names belong to their owners.

## License

[MIT](LICENSE). Copyright (c) 2026 DigitalAgent.
