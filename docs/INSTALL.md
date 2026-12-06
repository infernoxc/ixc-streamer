# Install IXC

## The normal way

1. Install **OBS Studio** if you don't have it yet ([obsproject.com](https://obsproject.com)), and **open it once**.
2. Open [Releases](https://github.com/infernoxc/ixc-streamer/releases/latest), scroll to **Assets** and click **`IXC-Setup-vX.Y.Z.exe`** (for example `IXC-Setup-v3.2.0.exe`). Run it from your Downloads folder.
   - **"Windows protected your PC"**: click **More info**, then **Run anyway**. This appears because IXC is a free project without a paid code-signing certificate. The download's checksum is listed in `SHA256SUMS.txt` next to it.
3. Choose **Express (recommended)**.
   - If OBS is open, the setup asks you to close it (**File > Exit**). OBS saves its settings when it closes, so IXC can only add its panels while it's closed.
4. Click **Finish**. IXC opens a setup assistant:

| Step | What happens |
|---|---|
| **OBS** | IXC turns on OBS's WebSocket server and adds a scene called **IXC Audio** (music player + chat voice) to all your scenes. It's invisible on stream; it only carries the sound. |
| **Platforms** | Click **Connect** for Twitch, Kick and YouTube, and sign in in your browser. Or just type your channel name: reading chat needs no sign-in. |
| **Sound check** | Play a test voice. Turn the chat voice and music ducking on or off. |
| **Phone** *(optional)* | Scan the QR code with your phone's camera. |
| **Overlays** | Add Now Playing, Chat, Viewers or Alerts to the scene that's on air. |
| **System test** | Checks everything. Anything wrong has a **Fix** button. |

Done. IXC lives in the tray (bottom right; click **^** if you don't see it). **Double-click the tray icon** to open IXC.

**IXC starts and stops with OBS.** When Windows starts, only the small tray icon starts. IXC itself opens when you open OBS and
closes about 20 seconds after you close OBS. Want it running all the time (for example for the phone remote without OBS)? IXC >
**Settings** > switch off **Start and stop with OBS**.
In OBS you'll find one **IXC** panel under **Docks**, with Chat, Music and Requests as tabs. Older separate IXC ChatBox / IXC Music panels are
removed when the setup runs with OBS closed.

## Optional: Streamer.bot
IXC works without it. If you want it too, tick **Also install and set up Streamer.bot** in the setup. It then:
- installs IXC into `C:\Stream Files\IXC Streamer` (your settings are copied there),
- uses the Streamer.bot you already have, or downloads the official copy into `C:\Stream Files\Streamer.bot` and checks its checksum,
- switches on Streamer.bot's WebSocket server (with a password for a new copy; its settings are backed up first) and links IXC to it,
- adds OBS to Streamer.bot if it has no OBS connection yet.

You still do these yourself: sign in to your platforms in Streamer.bot, and set up Kick.bot if you use it. If Streamer.bot was open, or showed a window on its first start, close it and run the setup again.
From a ZIP: `powershell -ExecutionPolicy Bypass -File scripts\install.ps1 -StreamerBot`.

## Optional: OBS plugins
The setup has a page with one tick box each for Advanced Scene Switcher, Aitum Multistream, Aitum Vertical, Move Transition, Autostarter and JrDockie. Ticked plugins are downloaded from their authors, checked against a fixed checksum and installed to `%ProgramData%\obs-studio\plugins`. A plugin you already have is left alone, and plugin settings and stream keys are not touched. Needs OBS 32 or newer.
From a ZIP: `powershell -ExecutionPolicy Bypass -File scripts\install.ps1 -Plugins all`.

## Updating
Run the new `IXC-Setup-vX.Y.Z.exe` the same way. Your settings, accounts, music queue and playlists stay; a backup is made first
(IXC > Updates & diagnostics > Backups). IXC also updates by itself when a new version is out (never while you're live).

## Advanced setup
Choose **Advanced** in the setup to decide:
- whether IXC starts with Windows,
- whether it changes OBS's settings,
- whether it adds a desktop icon.

## Without the setup program (ZIP)
Unzip `IXC-Suite-vX.Y.Z.zip` and double-click **`Install.bat`**. It does the same as the setup program.

## From source
```powershell
git clone https://github.com/infernoxc/ixc-streamer.git
cd ixc-streamer
powershell -ExecutionPolicy Bypass -File scripts\install.ps1
```
This builds IXC with the C# compiler that ships with Windows. Nothing is downloaded (unless you add `-StreamerBot`).

## What the setup changes on your PC
| Where | What |
|---|---|
| `%LOCALAPPDATA%\IXC-OBS\` | The program (`app\`), your settings, encrypted sign-ins, the music queue, logs, backups |
| Task Scheduler | "IXC for OBS": starts IXC when you log in (only for you) |
| Start menu | IXC, Uninstall IXC |
| `C:\Stream Files\` | Only if you ticked Streamer.bot: IXC (instead of `%LOCALAPPDATA%\IXC-OBS\`, which then only points there) and a new Streamer.bot |
| `%ProgramData%\obs-studio\plugins\` | Only for OBS plugins you ticked |
| OBS | Turns on the WebSocket server; adds the panels and the scene "IXC Audio" (a backup of OBS's settings file is made first) |

Nothing needs administrator rights, and no firewall rules or open ports are created.

## Updating
IXC tells you when a new version is out (**Home** or **System check > Updates**). Click **Update now**. IXC then:
1. backs up your settings,
2. downloads the update and checks its fingerprint,
3. installs it and restarts.

If the new version doesn't start, the previous one is put back automatically.
