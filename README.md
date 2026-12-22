# FrameSonic

*Your home cinema wall.*

![FrameSonic](images/FrameSonicheader2.png)

FrameSonic turns a TV into a digital poster display for your movie collection. It's open source software that runs on a Windows PC, and it shows posters of your media with the year, runtime, rating, critic scores and tagline. Posters are shown from your personal Plex collection or from TMDB with a free API key they offer. When Plex starts playing media from your collection, it displays the current playing poster along with a runtime display. If you have a Sonos solution, when music plays it will shows the album art and synced lyrics of the track.

It runs on your own computer. There is no account and no tracking.

## What it does

- **Posters:** a slideshow from your Plex library or from TMDB
- **Now Playing:** switches to whatever is playing on Plex (movies, TV episodes, Music), with a progress bar and optional screen dimming
- **Sonos:** album art, song and artist, a recently played list, and lyrics in time with the song when they can be found
- **Custom:** your own picture or slideshow, from a folder
- **Auto mode:** shows Sonos while music plays, posters otherwise
- Footer with year, runtime, rating, Rotten Tomatoes scores and tagline and optional clock
- Badge pictures for resolution, sound, video codec, aspect ratio, source and rating
- Colors that match each poster or album cover
- Your own header images, including animated GIFs
- Burn-in protection and quiet hours
- Control FrameSonic and change settings from your phone or the host PC

<p align="center">
  <img src="images/FrameSonicmusic3.png" alt="FrameSonic music screens" width="100%">
</p>

## What you need

- Windows 10 or later with Microsoft Edge
- A TV or monitor, ideally in portrait
- A Plex server [How to find your PLEX token](https://support.plex.tv/articles/204059436-finding-an-authentication-token-x-plex-token/), or a free [TMDB](https://www.themoviedb.org/) API key
- Optional: Sonos speakers on the same network

## How it works

It's two files and nothing needs installing:

- `server.ps1` is a small web server written in PowerShell. It listens on port 8787, serves the page, saves settings to `settings.json`, talks to Sonos, handles uploads, and fetches lyrics.
- `index.html` is the display: one self-contained page of HTML, CSS and JavaScript with no framework. Edge runs it full screen in kiosk mode and loads posters straight from Plex or TMDB.

`Start-PosterDisplay.bat` starts the server and launches Edge. No Python, Node or database, and nothing runs in the cloud. 
Place a shortcut for this file in your startup folder to have FrameSonic launch on Windows startup. 

## Getting started

1. Download this folder to your PC.
2. Double-click `Start-PosterDisplay.bat`. The display opens full screen.
3. Press **S** (or click the top-left corner) to open settings. Enter your Plex address and token, or a TMDB key, then use **Test connection**.
4. Optional: add `Start-PosterDisplay.bat` (or a shortcut to it) to your Windows startup folder (`shell:startup`) so it runs at logon.

### Phone control

Right-click `Setup-Remote.bat`, choose **Run as administrator**, and pick a PIN. It prints an address like `http://192.168.1.50:8787/remote` to open on your phone. This opens the port on your home network, so set a PIN.

<p align="center">
  <img src="images/FrameSonicsettings.png" alt="FrameSonic settings" width="100%">
</p>

### Badges and custom pictures

- Put badge images in a `badges` folder next to the app, in these sub-folders: `AspectRatio`, `Audio`, `MPAA`, `Resolution`, `Source` and `videocodec`.
- Put your own pictures in `custom\Single` (static) or `custom\Rotate` (slideshow), or upload them from the settings page.

The folders are created for you when the server starts. Badge images are not included in this project.

## Privacy

Everything runs on your own PC. Your Plex and TMDB keys stay in `settings.json`, which is plain text, so don't share it. The app only talks to your Plex server, TMDB, and a lyrics service ([LRCLIB](https://lrclib.net/)) while music is playing. It also loads fonts from Google Fonts and looks up song lengths for radio on Apple's iTunes search.

## Credits and notices

- This product uses the TMDB API but is not endorsed or certified by TMDB.
- Lyrics come from the community-run LRCLIB service.
- FrameSonic is not affiliated with Plex, Sonos or TMDB. Those names belong to their owners.

## License

[MIT](LICENSE). Copyright (c) 2026 DigitalAgent.
