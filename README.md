<div align="center">

<img src="docs/images/banner.png" alt="IXC Streamer - music, chat and chat voice for OBS" width="100%">

**Twitch, Kick, YouTube and Rumble chat, a chat voice and a music player in one free program for OBS.**

<a href="https://github.com/infernoxc/ixc-streamer/releases/download/v3.4.0/IXC-Setup-v3.4.0.exe"><img src="docs/images/download.svg" width="440" alt="Download IXC Streamer for Windows"></a>

Version 3.4.0, 3 MB. [All versions](https://github.com/infernoxc/ixc-streamer/releases) | [**Step-by-step guide**](docs/GUIDE.md) | [Install](docs/INSTALL.md) | [How to use](docs/USAGE.md) | [Something wrong?](docs/TROUBLESHOOTING.md)

<p align="center">
  <a href="https://youtu.be/LnB6nTee6ZI"><img src="docs/images/video-thumbnail.jpg" alt="Watch the IXC Streamer walkthrough on YouTube" width="560"></a><br>
  <b>▶ <a href="https://youtu.be/LnB6nTee6ZI">Watch the 4½ minute walkthrough</a></b>: what IXC does and exactly how to install it.
</p>

</div>

## Get started (5 minutes)

1. **Install OBS Studio** (free, [obsproject.com](https://obsproject.com)) if you don't have it, and open it once.
2. **Download IXC:** press the **Download IXC Streamer** button at the top of this page.
3. **Run it** from your Downloads folder.
   - If Windows says **"Windows protected your PC"**: click **More info**, then **Run anyway**. (IXC is free and has no paid
     signing certificate. The checksum is in `SHA256SUMS.txt` on the release page.)
   - Click **Express setup** (or **Custom** to tick the extras below). No admin rights needed. If OBS is open, the setup asks you to close it once.
   - **Optional extras in the setup:** install and connect **Streamer.bot**, and one tick box each for six OBS plugins (Advanced Scene Switcher, Aitum Multistream, Aitum Vertical, Move Transition, Autostarter, JrDockie). Plugins are downloaded from their authors and checked against a fixed checksum; nothing already installed is overwritten.
4. **IXC opens a short setup assistant.** Just follow it:
   - it **sets up OBS** by itself (panels, music player, chat voice),
   - you type your **channel names** (Twitch, Kick, YouTube, Rumble): that's enough to read chat,
   - optional: scan a **QR code** to control IXC from your phone,
   - it **runs a system test**; anything wrong has a **Fix** button.
5. **Open OBS and stream.** The IXC panel is under **Docks**. IXC sits in the tray (bottom right) and from now on **starts by
   itself when you open OBS**.

That's all. You never edit files, ports, JSON or firewall rules.
Want IXC to also **reply** in chat (commands, timers, thank-you messages)? Follow the 5-minute steps in IXC > **Platforms &
accounts > Your apps** (one free developer app per platform). Full walkthrough: [📖 Step-by-step guide](docs/GUIDE.md).

> **New to OBS, IXC or Streamer.bot?** Start with the step-by-step [First-time setup guide](docs/FIRST-TIME-SETUP.md).
> **Want to know what every feature does, in simple words?** Read [**Every IXC feature, explained**](docs/FEATURES.md).

## About

**IXC Streamer = IXC Music + IXC ChatBox in one program.** Twitch, Kick, YouTube and Rumble chat in one place, a chat voice (TTS), a music player
with song requests and channel point rewards, overlays, and a phone remote that works on mobile data. Made for OBS. **Streamer.bot is optional** (the setup can install and connect it for you).

[![Download](https://img.shields.io/github/v/release/infernoxc/ixc-streamer?label=download&color=e3141e)](https://github.com/infernoxc/ixc-streamer/releases/latest)
[![CI](https://github.com/infernoxc/ixc-streamer/actions/workflows/ci.yml/badge.svg)](https://github.com/infernoxc/ixc-streamer/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-e3141e.svg)](LICENSE)
![Windows 10/11](https://img.shields.io/badge/Windows-10%20%7C%2011-0078D4)
![OBS Studio](https://img.shields.io/badge/OBS%20Studio-30%2B-302E31)

## Screenshots
Screens below use sample data (made by the automated tests), not a real channel.

| Song requests | Phone remote: alerts | Phone remote: chat voice |
|---|---|---|
| <img src="docs/images/v3.4/song-requests.png" width="300" alt="Song request settings"> | <img src="docs/images/v3.4/phone-alerts.png" width="200" alt="Alerts tab on the phone"> | <img src="docs/images/v3.4/phone-voice.png" width="200" alt="Voice tab on the phone"> |

## What you get
| | |
|---|---|
| 💬 **One chat** | Twitch, Kick, YouTube and Rumble in one panel, with emotes, badges and roles. Reply to one platform or all of them. Show or hide each platform. |
| 🔊 **Chat voice (TTS)** | Reads chat out loud through OBS. Natural voices from Azure (your own free key), the free **Voicebox** / **VoiceStudio** apps on your PC, or optional ElevenLabs, with an offline Windows voice as a backup. Give people their own voice, or set one per role or platform. Pause, skip, queue, history. |
| 🎚 **Music ducking** | Music fades down smoothly while the voice speaks, then comes back to exactly where it was. |
| 🎵 **Music** | YouTube search and links, Spotify links (matched on YouTube), your own MP3/FLAC/… folders. Queue, shuffle, repeat, autoplay. Shuffle plays every song once before repeating. Playlists and history. |
| 🎚 **Audio routing** | Switch the **music** and the **chat voice** on or off **per platform** (for example music on Twitch and YouTube, not on Kick). Uses OBS audio tracks, needs one OBS output per platform (multistream). |
| 🙋 **Song requests** | `!sr song name` from chat, or **channel points only** (viewers redeem a "Request a song" reward that IXC creates on Twitch and Kick), with tick boxes for who can request, cooldowns, limits, banned songs/artists and a maximum length. `!wrongsong` removes your last request. |
| ⌨️ **Commands** | `!np` `!queue` `!skip` `!uptime` `!viewers`, ready-made `!commands` `!followage` `!clip` `!discord` `!socials`, and your own (`!discord`, `!socials`…) with permissions, cooldowns, platforms, a different answer per platform and OBS actions (`!brb` → BRB scene). Import from Streamer.bot. |
| ⏱ **Timers** | Repeating messages ("Follow me everywhere…") every N minutes, only after enough chat, only while live. Never repeats after a reconnect or restart. |
| 🎉 **Event messages** | Thank-you in chat for follows, subs, gifts, raids, Super Chats and members, with flood protection. |
| 🎬 **OBS control** | Direct OBS WebSocket connection: streaming / recording state, scene switching, show / hide sources, connection test. |
| 🛡 **Moderation** | Delete, time out and ban from the chat panel through each platform's official API. |
| 🛡 **Chat filters** | Links, caps, spam, copy-paste waves, banned words, block and allow lists, "subscribers only" on stream. You still see everything in your panel. |
| 👁 **Viewer counter** | Per platform and total. A number that's out of date is never shown as current. |
| 🖼 **Overlays** | Now Playing (full / compact / minimal), Up Next, Chat, Viewers, Alerts (follows, subs, raids, Super Chats), chat-voice indicator and a "Live on" badge. Style them in IXC and press **Add to OBS**. |
| 📱 **Phone remote** | Scan a QR code once, then control music, chat voice (one-tap on/off, voice choice) and chat from anywhere, with a separate **Alerts** tab for follows, subs, raids and reward claims. |
| 🚀 **Starts with OBS** | Open OBS and IXC is there; close OBS and IXC closes too. Only a tiny tray icon waits in the background. |
| 🩺 **System check** | One button checks everything; **Fix automatically** repairs it. Backups, diagnostics export, safe updates with rollback. |

## Requirements
- **Windows 10 (1903 or newer) or Windows 11.** Everything else IXC needs is built into Windows.
- **OBS Studio 30 or newer** (free, [obsproject.com](https://obsproject.com)).
- **Internet** for the platforms, neural voices, YouTube and the phone remote. Local music and the offline voice work without it.
- **No Streamer.bot and no OBS plugins needed.** IXC does chat, replies, commands, timers, event messages, chat voice, music and OBS by itself.
  To reply on Twitch, YouTube and Kick, create a free developer app once per platform with your own account (steps inside IXC, about
  5 minutes each). Streamer.bot still works as an optional bridge if you run it.

## Honest limitations
- **Free Edge voices:** Microsoft now refuses its free "Read aloud" voices (HTTP 403). IXC says so and uses your Windows voice; for natural voices use a free Azure Speech key, the free Voicebox / VoiceStudio apps, or ElevenLabs. Voice models have their own licences (some forbid commercial use).
- **Not yet verified on real accounts:** Kick reward claims, reward creation on Twitch / Kick, and the real Voicebox, VoiceStudio and ElevenLabs services (tested against stand-ins). See [CHANGELOG.md](CHANGELOG.md).
- **Reading chat** on Kick and YouTube uses the same public connections their websites use, and these can change. Replying uses the official APIs (you sign in).
- **Followers:** follower alerts and "followers only" checks work on Twitch (signed in), Kick and Rumble. YouTube doesn't share them.
- **Spotify** audio can't be streamed. IXC plays the same song from YouTube. Public Spotify playlists and albums need no keys; IXC reads Spotify's public player page, which shows at most the first 100 songs.
- **TikTok, Instagram and Facebook Live** aren't supported: TikTok has no official chat API, Instagram and Facebook need an app approved by Meta.
- **Music copyright:** use music you're allowed to stream (for example NCS or StreamBeats). Platforms mute or strike copyrighted music.

## Documentation
[**Every feature explained**](docs/FEATURES.md) · [Changelog](CHANGELOG.md) · [Chat voices](docs/VOICES.md) · [Step-by-step guide](docs/GUIDE.md) · [Install](docs/INSTALL.md) · [Usage](docs/USAGE.md) · [Troubleshooting](docs/TROUBLESHOOTING.md) · [Update & uninstall](docs/UNINSTALL.md) · [All settings](docs/CONFIGURATION.md)
· For developers: [Architecture & API](docs/ARCHITECTURE.md) · [Developer setup (relay, sign-in apps)](docs/DEVELOPER-SETUP.md) · [Releasing](docs/RELEASING.md) · [Contributing & tests](CONTRIBUTING.md)

## Privacy and security
- Everything runs **on your PC**. IXC only listens on your PC's own address (`localhost`) and refuses requests from websites.
- **Sign-ins and keys are encrypted** for your Windows user and never written to settings files, logs or diagnostics.
- The **phone remote** dials *out* to a relay. Nothing on your PC is opened to the internet. Each phone gets its own key, which you can rename or remove at any time. QR codes work once and expire after 5 minutes. Details: [SECURITY.md](SECURITY.md).

## License and credits
Code © 2026 **Ishan (InFerNoxC)**, [MIT License](LICENSE). OBS Studio, Streamer.bot, Twitch, Kick, YouTube, Rumble, Spotify,
Microsoft's voices and Cloudflare belong to their owners: see [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md). Not affiliated with any of them.

<div align="center"><sub>Made by <a href="https://github.com/infernoxc">InFerNoxC</a> for multistreamers who are tired of five windows.</sub></div>
