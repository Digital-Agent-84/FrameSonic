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
- A Plex server [How to find your PLEX token](https://support.plex.tv/articles/204059436-finding-an-authentication-token-x-plex-token/), or a free [TMDB](https://www.themoviedb.org/) API key
- Optional: Sonos speakers on the same network

## How it works

There's nothing to install. FrameSonic is a small set of plain files that run with what Windows already has:

* `server.ps1` is a small web server written in PowerShell. It listens on port 8787, serves the page, saves your settings to `settings.json`, talks to Sonos, handles uploads, and fetches lyrics.
* `index.html` is the display: one self-contained page of HTML, CSS and JavaScript with no framework. Edge runs it full screen in kiosk mode and loads posters straight from Plex or TMDB.
* `Start-PosterDisplay.bat` starts the server and launches Edge. Put a shortcut to it in your startup folder (`shell:startup`) to have FrameSonic launch when Windows starts.
* `Setup-Remote.bat` is optional. Run it once as administrator to allow phone control on your home network and set a PIN.
* `Clear-Cache.ps1` empties the saved poster images and restarts the display. The settings page runs it for you.

A few folders are created or used as you go: `badges` for your badge pictures, `custom` for your own images, and `profile` for Edge's saved data and poster cache. Header images sit in the app folder.

No Python, Node or database, and nothing runs in the cloud.
## Getting started

1. **Download these 5 files** and put them together in one folder:

    - **`server.ps1`**: the small PowerShell web server that talks to Plex, TMDB and Sonos, saves your settings, and takes commands from the phone remote.
    - **`index.html`**: the display itself, which draws the posters, footer, lyrics and Now Playing screen on your TV.
    - **`Start-PosterDisplay.bat`**: starts the server and opens Edge in fullscreen kiosk mode. This is the file you add to your Windows startup folder.
    - **`Setup-Remote.bat`**: one-time setup that lets your phone reach the admin page over your network, so you can use `/remote`.
    - **`Clear-Cache.ps1`**: empties Edge's saved poster cache and sets the cache size limit that the start script uses.




1. Download this folder to your PC.
2. Double-click `Start-PosterDisplay.bat`. The display opens full screen.
3. Press **S** (or click the top-left corner) to open settings. Enter your Plex address and token, or a TMDB key, then use **Test connection**.
4. Optional: add `Start-PosterDisplay.bat` (or a shortcut to it) to your Windows startup folder (`shell:startup`) so it runs at logon.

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
