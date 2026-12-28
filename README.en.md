# SSH Image Paste

**Take a local screenshot and paste it into an AI CLI on your SSH server with Alt+V.**

[中文](README.md) · [Troubleshooting (中文)](docs/troubleshooting.md) · [MIT License](LICENSE)

## The problem

You connect from your local computer to a server over SSH, then run tools such as **Claude Code CLI, Codex CLI, or Antigravity CLI** in the server terminal. You take a screenshot locally, return to the remote CLI, and press Alt+V, but no image attachment appears. You may see `clipboard unavailable` or an unreachable X11 server instead.

The screenshot lives in your **local clipboard**, while the CLI runs on the **server** and reads the server's clipboard. SSH forwards text and keystrokes; it does not automatically synchronize image clipboards. A headless Linux server may not have a graphical clipboard at all.

## What this project does

It bridges those clipboards in the background. After one-time setup, your workflow is simply:

**Take a local screenshot → focus the remote CLI input → press Alt+V → get an image attachment.**

The local client reads the screenshot, uploads its PNG through SSH, puts it into a dedicated remote X11 clipboard, and triggers the CLI's native paste operation. No server desktop, VNC, X11 network forwarding, or user systemd session is required.

> **Local host support: the included client currently runs on Windows; the remote host runs Linux.** For macOS, ask Claude Code to adapt the local hotkey and screenshot-reading code while reusing the server helper and PNG transport protocol. A tested macOS client is not included. CLI names above describe the use case; native paste shortcuts vary by tool/version, as noted below.

## Requirements

- Windows 10/11, Windows PowerShell 5.1, OpenSSH client, AutoHotkey **v2**.
- VS Code stable by default; set `AppExe=Code - Insiders.exe` for Insiders.
- Linux with Bash, Xvfb, xclip, xauth, xdpyinfo, timeout, flock, and openssl.
- A CLI version supporting **native Alt+V image paste from X11**. Different tools/versions use different shortcuts; this is not a claim of universal Codex/agy/Claude compatibility.
- A known SSH host alias with working non-interactive key authentication.

## Install on the Linux server

```bash
git clone https://github.com/IdKomorebi/ssh-image-paste.git
cd ssh-image-paste
# Debian/Ubuntu, if dependencies are not already available:
sudo apt-get install xvfb xclip xauth x11-utils util-linux openssl coreutils
bash server/setup.sh --display :99 --configure-shell
source ~/.config/ssh-image-paste/env.sh
~/.local/bin/ssh-image-paste-server --display :99 self-test
```

`self-test` replaces that display's clipboard with a fixture and checks exact PNG bytes. The installer backs up `.bashrc` before adding an environment source line. Omit `--configure-shell` to leave `.bashrc` untouched.

If only xclip is missing, `--user-xclip` downloads and extracts it from your configured Debian/Ubuntu apt repository without sudo. Its shared libraries and all other dependencies must already exist. Missing Xvfb/libraries still require administrator assistance. Third-party binaries are not bundled.

The service uses a private Xauthority cookie and `-nolisten tcp`. It refuses to adopt an unrelated existing display. If `:99` is occupied, choose another free number and use that number on both ends.

## Install on Windows

Create a `%USERPROFILE%\.ssh\config` alias for each server, install the helper on each, and verify `ssh myserver "echo ok"` works without a password. Confirm the fingerprint manually on the first connection. Use the same aliases in VS Code Remote-SSH.

```powershell
git clone https://github.com/IdKomorebi/ssh-image-paste.git
cd ssh-image-paste
winget install --id AutoHotkey.AutoHotkey --exact
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\windows\install.ps1 -Start
```

The installer writes ignored `windows/config.ini`, creates a **SSH Image Paste** desktop shortcut, and optionally starts the hotkey. There is no main window: look for the **H** tray icon. Double-clicking again replaces the existing instance. Start the shortcut again after reboot; startup registration is not enabled.

The shortcut runs `AutoHotkey64.exe` with the `.ahk` script. A separately compiled executable is unnecessary. The execution policy flag is process-scoped; system policy is not changed.

## Load the environment BEFORE starting the remote CLI

In the actual VS Code Remote-SSH terminal:

```bash
source ~/.config/ssh-image-paste/env.sh
printf 'DISPLAY=%s\nXAUTHORITY=%s\n' "$DISPLAY" "$XAUTHORITY"
# Start your CLI here.
```

**Exit and restart an already-running CLI after loading the environment.** Existing processes and old tmux terminals do not automatically inherit later changes. Restarting the Windows hotkey cannot fix the remote process environment.

Take a screenshot, focus the remote CLI input, and press **Alt+V**. Confirm that an image attachment appears before submitting your prompt. You may connect SSH before or after starting the hotkey.

## Configuration and boundaries

See [windows/config.example.ini](windows/config.example.ini). `clipboard` is the default. Optional `path` mode saves a private server-side PNG, replaces the local clipboard with its path, and sends Ctrl+V. Whether that path becomes an attachment depends on the terminal/CLI's bracketed-paste behavior.

- **Automatic (default)**. With `HostName=auto`, each Alt+V resolves the active VS Code title's `[SSH: myserver]` to `myserver`. The installer skips the single-host SSH check. With no image, no valid marker or multiple markers, the hotkey passes Alt+V through without uploading.
- **Fixed host**. Keep an existing `HostName=myserver` or install with `-HostName myserver` to check SSH at setup and always upload images to that host, including from local VS Code windows.

Check the title before pasting. File and workspace names can also contain a marker. Restore the default `window.title` if a custom title hides it. The hotkey covers the entire VS Code **window** and cannot detect an additional SSH session opened inside a terminal. Focus the intended CLI input. If the active window or detected host has changed when the upload finishes, the script skips automatic key forwarding.

No polling or continuous screen capture occurs. Temporary transfer PNGs are removed. The last remote clipboard image remains available until replaced or the display is stopped; path-mode images remain in `~/.cache/ssh-image-paste/images/`. CLIs sharing one display share the last image. The private X11 cookie does not isolate programs running as the same Linux user.

## Diagnostics

```bash
~/.local/bin/ssh-image-paste-server --display :99 status
~/.local/bin/ssh-image-paste-server --display :99 ensure
~/.local/bin/ssh-image-paste-server --display :99 stop
```

Windows log: `%LOCALAPPDATA%\ssh-image-paste\paste-image.log`.
Server log: `~/.local/state/ssh-image-paste/display-99/Xvfb.log`.
Exit the hotkey from the tray menu. No systemd service is installed; sourcing the environment or the next upload starts the managed display when necessary.

## Tests

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tests\windows-smoke.ps1
```

```bash
# Requires dependencies and a free :199. Does not edit .bashrc.
bash tests/server-smoke.sh
```

Tests cover binary transport, quoting, installation, concurrency, exact PNG round trips, invalid input, permissions, X11 authentication, display collision refusal, and restart. Windows tests also check script syntax and title parsing when AutoHotkey v2 is installed in a standard location. Native attachment UI behavior remains CLI/version-specific and requires an interactive check.

After installing the server helper, run the optional end-to-end test on a free test display:

```powershell
powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -File .\tests\ssh-roundtrip.ps1 -HostName myserver -Display :199
```

It generates a fixture without reading your Windows clipboard, replaces the selected test display's clipboard, compares PNG SHA-256, and verifies every decoded pixel. Stop the test display with `ssh-image-paste-server --display :199 stop` afterward.

## Uninstall

Exit H and remove the Windows shortcut/project. On Linux stop the managed display, remove the source line added to `.bashrc`, then remove the helper and this project's config/state/cache directories as needed. Never remove sockets or locks belonging to unrelated X11 services.

MIT-licensed scripts. AutoHotkey, Xvfb, and xclip are independent dependencies under their own licenses. See the [X.Org authentication documentation](https://www.x.org/guide/communication/) for the cookie mechanism.
