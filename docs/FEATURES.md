# Every IXC feature, explained simply

This page is for people who know nothing about IXC yet. Each part says **what it is**, **why you would want it**, **how to use it** and **what to do if it doesn't work**. You can read just the part you need.

Words you will see:
- **OBS** is the free program most streamers use to go live. IXC works with it.
- **Platform** means Twitch, Kick, YouTube or Rumble.
- **Dashboard** is the IXC window. Open it from the tray icon (bottom right of Windows, near the clock) or from the Start menu.
- **Panel / dock** is a small window inside OBS. IXC adds one panel called **IXC**, under **Docks** in OBS.
- **TTS** (chat voice) means the computer reading chat messages out loud.

Contents: [Install](#1-installing-ixc) · [Connect your channels](#2-connecting-your-channels) · [Chat](#3-the-chat-panel) · [Chat voice](#4-chat-voice-tts) · [Music](#5-music) · [Song requests](#6-song-requests) · [Channel point rewards](#7-channel-point-rewards-and-sounds) · [Commands](#8-commands) · [Timers](#9-timers) · [Event messages and alerts](#10-event-messages-and-spoken-alerts) · [Chat filters](#11-chat-filters) · [Moderation](#12-moderation) · [Overlays](#13-overlays) · [Phone remote](#14-phone-remote) · [OBS control](#15-obs-control) · [Streams page](#16-streams-page) · [Streamer.bot](#17-streamerbot-optional) · [OBS plugins](#18-optional-obs-plugins) · [Check, repair, backup, update](#19-system-check-repair-backups-and-updates) · [Privacy](#20-privacy-and-safety) · [Problems](#21-common-problems-and-fixes)

---

## 1. Installing IXC
**What it is:** a normal Windows installer, `IXC-Setup-v<version>.exe`, from the [Releases page](https://github.com/infernoxc/ixc-streamer/releases/latest).

**How to use it**
1. Install OBS Studio first (free from obsproject.com) and open it once.
2. Download the installer under **Assets** on the Releases page and run it.
3. If Windows says **"Windows protected your PC"**, click **More info**, then **Run anyway**. This appears because IXC is free and has no paid signing certificate. The file's fingerprint is in `SHA256SUMS.txt` on the same page if you want to check it.
4. Choose **Express setup** for the normal choices, or **Custom** to see every option.

**Optional extras the installer can do for you** (each is a tick box):
- **Streamer.bot:** downloads the official Streamer.bot, checks it, puts it next to IXC, switches on its WebSocket server, connects it to OBS and links IXC to it. You don't edit anything yourself. If you already have Streamer.bot, IXC finds and uses that copy.
- **Six OBS plugins**, one tick box each: Advanced Scene Switcher, Aitum Multistream, Aitum Vertical, Move Transition, Autostarter, JrDockie. They are downloaded from their authors and checked against a fixed fingerprint. A plugin you already have is never overwritten. Your plugin settings and stream keys are never touched.
- **Start with Windows / Desktop shortcut:** choose whether IXC should start by itself and whether to add a shortcut.

**Where files go:** if you pick the Streamer.bot extra, IXC and Streamer.bot live in `C:\Stream Files`. Without it, IXC uses your normal app-data folder. Your settings are kept when you update.

**After installing**, a short **setup assistant** opens. It sets up OBS (panel, music player, chat voice), asks your channel names, can show a QR code for your phone, and runs a system test. Anything wrong has a **Fix** button.

**If it doesn't work:** see [Troubleshooting](TROUBLESHOOTING.md) or run **System check** (part 19).

---

## 2. Connecting your channels
**What it is:** the **Platforms & Accounts** page. It tells IXC which channels to read.

**Reading chat (easy):** type your channel name, or paste your channel link, for Twitch, Kick and YouTube. A handle like `@yourname` also works for YouTube. For Rumble, paste your **Live Stream API** link from your Rumble account. That is enough to read chat; no sign-in is needed.

**Status words:** each platform shows **Connected** or **Not connected**. A platform that is fine but you are simply not live right now (YouTube, Rumble) still shows **Connected**. If one platform has a problem, the others keep working. Use the **Open channel** button to check you typed the right channel.

**Replying, moderating, viewer numbers and creating rewards (needs a sign-in):** Twitch, Kick and YouTube only let an app act for you if you make a free developer app once and sign in. The page shows the exact steps and the exact address to paste for each platform (about 5 minutes each). Your keys are stored **encrypted** on your PC and never shown again. Rumble does not allow apps to send chat messages.

**Two YouTube streams at once (horizontal and vertical):** if you stream a vertical YouTube broadcast next to your normal one, IXC reads **both** chats into the same list. It looks for the second one by itself. If it can't find it, paste its link in **Vertical stream link**. Replies go to the main broadcast.

**Streamer.bot as a helper:** if Streamer.bot is running, IXC can send replies through it for platforms you have not signed in to. Set it to **Never** if you want IXC alone.

**If it doesn't work:** check the channel name, press **Reconnect**, then run **System check**.

---

## 3. The chat panel
**What it is:** all your chats in one list, in OBS (the **Chat** tab of the IXC panel) and in the dashboard.

**What you see:** each message has a coloured tag (TWITCH, KICK, YT, RUMBLE), the person's name, badges, emotes and role. At the top: how many people are **watching** and how many are **chatting** (wrote in the last 10 minutes). Click a platform name at the top to hide or show it in your panel.

**How to use it**
- **Reply:** type at the bottom. The button on the left picks **ALL** or one platform. Type `!` for command suggestions and `@` for name suggestions.
- **Click a message** to reply to that person, give them their own voice, never read them aloud, or hide them everywhere.
- Messages your filters caught stay visible but dimmed, with the reason. They are hidden only on stream.

**If it doesn't work:** to *read* chat you only need the channel name. To *reply* you need to sign in (part 2).

---

## 4. Chat voice (TTS)
**What it is:** IXC reads chat messages out loud on your stream, through a source in OBS. Music gets quieter while the voice speaks and comes back after (**ducking**), and your normal volume is never changed.

**Turn it on:** press **🔈 Voice off/on** in the chat panel, on your phone, or on the dashboard Home page. **⏸** pauses it (messages wait), **Skip** stops the current message, **Clear** empties the waiting list.

**Chat voice page settings:** default voice, speed, pitch and volume; what is read (platforms, roles, emotes, emoji, links); limits for busy chat; people and words that are never read. **`!tts your message`** is read first. A read mode **"Only !tts"** reads nothing else.

**Choosing a voice: your options**
- **Windows voices** (always there, offline, free). This is the safe backup. Install **Hindi** and **English (India)** in Windows Settings > Time & language > Speech for more.
- **Azure Speech** (natural voices, including Indian English and Hindi). Make a free Azure Speech resource, paste its region and key, press **Save**. IXC then lists the voices Azure offers.
- **Voicebox and VoiceStudio** (free programs that make voices on your own PC). Install one, open it, download a voice model inside it, and leave it open. IXC finds it by itself and lists its voices. Some voice models do not allow commercial use, so check before using one on a paid stream.
- **ElevenLabs** (optional, online). Paste your own API key. The free plan is small and not meant for monetised streams.
- **Microsoft's free Edge voices** no longer work (Microsoft refuses them). IXC says so plainly and uses the Windows voice instead.

**Backup rule:** if a chosen voice fails (app closed, key wrong, no internet), the Windows voice in the **same language** reads the message when **Offline backup voice** is on. IXC never switches to a different language by itself.

**Preview:** **🎧 Preview here** plays a test sentence only in the dashboard, not on stream.

**Voices for people:** give your regulars their own voice, speed and volume, or set one voice for moderators, VIPs, subscribers or a whole platform (the **Voices for people** page).

**Pronunciations:** write `word=how to say it` lines (for example `gg=good game`) for words that sound wrong.

**Chat commands for moderators:** `!ttsskip`, `!ttson`, `!ttsoff`, and optional ones such as `!ttsvoice`, `!ttsvolume`, `!ttsspeed`, `!ttspause`, `!ttsresume`, `!ttsclear`.

More detail: [VOICES.md](VOICES.md).

**If you hear nothing:** run **System check**. It tells you if the OBS voice source is missing, the voice failed, or music routing is off.

---

## 5. Music
**What it is:** a music player that plays inside OBS, controlled from the IXC panel, the dashboard or your phone.

**Where music comes from**
- **YouTube:** search for a song, or paste a link.
- **Spotify links:** paste a song, playlist or album link. IXC plays the same song from YouTube (Spotify audio itself can't be streamed). Public playlists and albums need no keys and show at most the first 100 songs.
- **Your own files:** **Music > Add a music folder** (MP3, FLAC and more). They appear in search like any other song.

**Adding:** press **Enter** to add to the queue, **Shift+Enter** to play now.

**Controls:** play, pause, skip, previous, volume, shuffle (plays every song once before repeating), repeat, autoplay, playlists and history. **Start music when OBS opens** continues where it stopped.

**The queue is saved**, so restarting OBS, IXC or the PC loses nothing.

**Music goes to:** **ALL**, **TWITCH**, **KICK**, **YOUTUBE** or **OFF**. If you multistream with separate OBS audio tracks, tell IXC which track each platform uses (the **Audio routing** page). IXC switches the tracks and then checks with OBS that it worked.

**Text files for other tools:** `nowplaying.txt`, `viewers.txt` and `viewers-total.txt` in IXC's `output` folder. In OBS use **Text (GDI+) > Read from file**.

**Copyright:** use music you are allowed to stream. Platforms mute or strike copyrighted music.

---

## 6. Song requests
**What it is:** viewers ask for songs and they join your queue.

**How viewers ask:** `!sr song name` or `!sr <YouTube link>` (`!song` also works). They can undo their last request with `!wrongsong`.

**Settings (Song requests page)**
- **Who can request:** tick boxes for everyone, followers, subscribers, VIPs, moderators, and you.
- **Viewers need channel points:** when on, only you and your moderators can type `!sr`. Everyone else must **redeem your "Request a song" reward** (Twitch and Kick). Without the points, a viewer cannot add a song.
- Cooldowns, the most songs waiting (in total and per person), the longest song allowed, banned songs and banned artists, whether links or searches are allowed, and whether IXC replies in chat.
- Requests show **who asked**. Remove or play them from the Song requests page, the music panel or your phone.
- Platforms: Twitch, Kick, YouTube and Rumble chat commands work. Channel point redeems exist only on Twitch and Kick.

**Setting up the reward:** see part 7. The reward must exist on Twitch / Kick before viewers can use it.

---

## 7. Channel point rewards and sounds
**What it is:** the **Rewards & sounds** page. You make channel point rewards **inside IXC**, and IXC creates them on Twitch and Kick for you. When a viewer redeems one, IXC does something.

**What a reward can do (its action)**
- **Song request** (the viewer types the song).
- **Run a command** (for example skip the song, shuffle, change volume, pause).
- **Play a sound** (one of your uploaded sound files).
- **Read the viewer's message aloud** with the chat voice.
- **Send a chat message** (for example "{user} says: time to drink water!").
- **Nothing** (only counts the claim).

**Each reward has:** title, cost, description, what the viewer types, cooldown, colour and which platforms. Nine ready-made rewards are included.

**Creating them on Twitch / Kick:** needs your own free developer app and sign-in (part 2), and for Twitch an **Affiliate or Partner** channel. IXC creates and updates rewards that you save. If IXC is not signed in, create a reward with the **same title** on the platform yourself and IXC will match it by name.

**Refunds:** if a song request fails, IXC gives the points back (only for rewards IXC created itself).

**Sound effects:** upload up to 20 sound files (or give a file path), each with a name, volume and cooldown. Viewers can use `!sound name` and `!sounds`. Sounds play through the IXC voice source in OBS.

**Where claims come from:** Twitch, Kick, Streamer.bot, or IXC's own web address. The same claim twice counts once.

---

## 8. Commands
**What it is:** chat commands starting with `!`. The **Commands** page lists ready-made ones (`!np`, `!queue`, `!skip`, `!uptime`, `!wrongsong`, `!viewers`, `!followage`, `!clip`, `!discord`, `!socials`, voice and music commands) and lets you add your own.

**Each command has**
- **Name and other names** (for example `!discord`, `!dc`).
- **Answer** text. You can use `{user}`, `{song}`, `{queue}`, `{uptime}`, `{viewers}`, `{count}`, `{args}` and more.
- **Who** can use it: everyone, followers, subscribers, VIPs, moderators, or only you.
- **Cooldown** for everyone and per person (moderators skip cooldowns).
- **Platforms** where it works, and optionally a **different answer per platform**.
- **OBS action:** switch scene or show/hide a source (for example `!brb` for moderators switches to your BRB scene).

**Import from Streamer.bot:** lists Streamer.bot commands IXC doesn't have yet. Streamer.bot only shares the names, so you type each answer once.

---

## 9. Timers
**What it is:** messages that post by themselves every few minutes, such as "Follow me everywhere…".

**Each timer has:** the message, how many minutes between posts, how many chat messages must come in between (so it never talks to an empty chat), the platforms, and **only while live**. Each timer shows why it is waiting. **Send now** posts it immediately.

**Safe by design:** timers never repeat after a reconnect or restart, and two timers never post back to back.

---

## 10. Event messages and spoken alerts
**Event messages:** a thank-you in chat when someone follows, subscribes, gifts subs, raids, sends a Super Chat / Rant, or becomes a YouTube member. It appears on the platform where it happened. `{user}` is the person and `{amount}` the amount. A burst (follow bots, gift bombs) posts only once per event type and platform per cooldown. All are **off by default**; you switch on the ones you want.

**Spoken alerts:** IXC can read those same events out loud (**off by default**), with an optional sound first, your own text for each kind, and one message per burst.

**Alerts on your phone:** the phone's **Alerts** tab lists follows, subs, gifts, raids, Super Chats and reward claims with filters (part 14).

---

## 11. Chat filters
**What it is:** the **Chat filters** page. It decides what is read aloud or hidden on stream. **You still see everything in your own panel.**

**Filters you can set:** links, too many capital letters, repeated characters, very long messages, the same person repeating, copy-paste spam waves, strange characters and banned words (`*` works as a wildcard). Each filter can be **Off**, **Don't read it out**, or **Hide on stream**.

**People lists:** always-hide and never-filter lists. Options let moderators (and optionally subscribers) skip the filters.

---

## 12. Moderation
**What it is:** delete a message, time someone out or ban them straight from the chat panel. IXC uses each platform's **official** moderation tools, so you must be signed in to that platform (part 2).

---

## 13. Overlays
**What it is:** things that show on your stream: **Now Playing** (full, compact or minimal), **Up Next**, **Chat**, **Viewers**, **Alerts** (follows, subs, raids, Super Chats), a chat-voice indicator and a "Live on" badge.

**How to use it**
1. Open **Overlays** and pick one.
2. Change layout, font, colours, size, animation and what to show. Every control shows the value really in use (not just "default"), colours show their code, and **↺ Reset** puts a colour back. A preview updates as you go.
3. Press **Add to OBS (current scene)**. Later style changes still apply live.

Overlays are transparent and come back by themselves if IXC restarts.

---

## 14. Phone remote
**What it is:** control IXC from your phone, from anywhere (mobile data, another Wi-Fi). No app and no account.

**How to use it:** on the PC choose **Phone remote > Show QR code** and scan it with your phone camera. The page opens and connects. The link is temporary and closes when IXC closes or after 30 minutes without a phone, so scan again next time (a permanent relay is optional, see [DEVELOPER-SETUP.md](DEVELOPER-SETUP.md)).

**Tabs on the phone**
- **Music:** play, pause, skip, volume, queue, add songs, music destination.
- **Chat:** read and reply, platform filter, watching/chatting counts.
- **Voice:** voice on/off, pause, skip, choose the voice (grouped by engine), volume, speed, platforms. A **TTS on/off** button at the very top works from any tab.
- **Alerts:** follows, subs and members, gifts, raids, Super Chats and reward claims, with filters and a badge for new ones.
- **Status:** viewers, connections and delay.

**Managing phones:** on the PC, **Phone remote** lists your phones. Rename, disconnect or remove each one.

---

## 15. OBS control
**What it is:** the **OBS Control** page. It shows the OBS connection, version, whether you are **Streaming / Recording**, scene buttons, and show/hide for sources in the current scene. IXC finds OBS and its WebSocket password by itself. Only fill in address and password for OBS on another PC or a changed port. OBS 28 or newer.

---

## 16. Streams page
**What it is:** shows the state of your Twitch / YouTube / Kick outputs (not configured, ready, error, connecting, streaming), read from OBS settings and the Aitum Multistream plugin. **Stream keys are never shown**, only whether they are set. Starting and stopping through Aitum is optional and off until tested.

---

## 17. Streamer.bot (optional)
**What it is:** a separate free program many streamers use for chat actions. **IXC works without it.** If you want it, the installer can install and connect it for you (part 1), and the **Streamer.bot** page shows whether IXC is connected, can start it with IXC, and can test the connection.

**Why it can help:** IXC can send replies through it for platforms you have not signed in to, and IXC can import its command names.

---

## 18. Optional OBS plugins
**What they are:** six third-party OBS plugins the installer can add (tick boxes): **Advanced Scene Switcher** (automatic scene changes), **Aitum Multistream** (stream to several platforms), **Aitum Vertical** (a vertical canvas for short clips), **Move Transition** (animated scene transitions), **Autostarter** (start programs with OBS), **JrDockie** (save and load dock layouts). They belong to their authors and keep their own licences. IXC does not need them.

---

## 19. System check, repair, backups and updates
**System check > Run check** tests OBS, the IXC sources, music audio, the chat voice, each platform, sign-ins, the phone relay, the internet, settings and updates. A red item has a **Fix automatically** button.

**Repair tools:** reconnect everything, add IXC to OBS again, add the IXC panel, reload all overlays and panels, repair the voice, clear caches, reset settings (keeps your port).

**One panel only:** IXC keeps a single **IXC** panel in OBS and removes the old separate "IXC ChatBox" and "IXC Music" panels (**System check > Use one panel**). Panels you made yourself are never removed.

**Backups:** **Back up now** and **Restore**. IXC also backs up before every update.

**Export diagnostics:** a ZIP to send when asking for help. It contains no passwords, keys, sign-ins or IP addresses.

**Updates:** when **Home** shows **Update now**, press it. IXC backs up, downloads, checks the file's fingerprint, installs and restarts. If the new version doesn't start, the old one comes back by itself. You can also just run a newer installer; settings are kept.

**Starts with OBS:** open OBS and IXC starts; close OBS and IXC stops. Only a small tray icon waits in the background.

---

## 20. Privacy and safety
- IXC runs **on your PC** and listens only on your own computer's address. Other websites are refused.
- **Sign-ins and keys are encrypted** for your Windows user and never written to logs, settings files or diagnostics.
- The **phone remote** connects *out* to a relay or tunnel. Nothing on your PC is opened to the internet. Each phone has its own key you can remove. QR codes work once and expire after 5 minutes.
- Voice apps (Voicebox, VoiceStudio) are contacted on your PC only. Online voices (Azure, ElevenLabs) receive only the messages read with that voice.
- Details: [SECURITY.md](../SECURITY.md).

---

## 21. Common problems and fixes
| Problem | Try this |
|---|---|
| Windows says "protected your PC" | **More info > Run anyway** (free app, no paid signing certificate). Compare the checksum on the release page if you like. |
| A platform says **Not connected** | Check the channel name or link, press **Reconnect**, run **System check**. |
| I can read chat but can't reply | Replying needs a sign-in with your own free developer app (part 2), or Streamer.bot running. |
| YouTube says Connected but no chat | It reads chat when you are live; IXC checks every 30 seconds. |
| No chat voice | Switch it on (**🔈**), run **System check**, check the OBS voice source and the voice you picked. |
| Voice says "refused (403)" | Microsoft blocks its free voices. Use Windows voices, Azure, Voicebox / VoiceStudio or ElevenLabs. |
| Voicebox / VoiceStudio voices missing | Open the app and download a voice model in it, then press **Find voices**. |
| No music on one platform | Check **Music goes to** and the **Audio routing** page tracks. |
| Viewers can request songs without points | Switch on **Viewers need channel points**, and make sure the reward exists on Twitch / Kick. |
| Reward not on Twitch / Kick | You need your own developer app and sign-in; Twitch needs Affiliate or Partner. Or create a reward with the same title yourself. |
| Two IXC panels in OBS | **System check > Use one panel**. |
| Something else | **System check > Export diagnostics** and open an issue. Never post stream keys or passwords. |

More: [Troubleshooting](TROUBLESHOOTING.md) · [Step-by-step guide](GUIDE.md) · [First-time setup](FIRST-TIME-SETUP.md) · [All settings](CONFIGURATION.md)
