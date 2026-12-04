# HAOS AI Automation Desktop

An Ubuntu 24.04 LTS ARM64 desktop for Home Assistant OS, including Raspberry Pi installations. It runs XFCE, Google Chrome Stable, the ChatGPT desktop app with Codex, and Obsidian Desktop in one virtual session. Home Assistant Ingress provides access to the desktop, and the session keeps running when the viewer closes.

## Install on Home Assistant OS

1. In Home Assistant, go to **Settings → Apps → Install app**. Open the top-right menu and select **Repositories**.
2. Add `https://github.com/oirehT/haos-ai-docker-automation-image`, then install **AI Automation Desktop** from the app store.
3. Select **Start**, then **Open Web UI** to open the desktop.

## Desktop and access

Home Assistant administrator access controls the desktop. The app uses Ingress without publishing a VNC port on the host. Anyone with access to the desktop can interact with its signed-in applications.

Home Assistant applies the app's [AppArmor profile](desktop/apparmor.txt) when it creates the container. The profile permits the mount operations Bubblewrap needs to start the Codex sandbox and runs in enforcing mode. Updating the installed app applies the new profile and retains its persistent `/data`.

The image includes Ubuntu's OpenSSH client for outbound connections from desktop automations. SSH configuration and known hosts in `~/.ssh` persist with the desktop user's home. When the Home Assistant Tailscale app provides a route and MagicDNS resolution, `ssh` can use that connection to reach other tailnet devices.

GitHub CLI is available on the desktop's default `PATH` and its configuration and credentials persist across app updates. CodexBar reports the signed-in account's Codex usage and weekly Pace when available. The image includes `uv` and `uvx` for Python projects.

## Downloads and persistent state

The public image contains Ubuntu, XFCE, noVNC, `uv`, and the startup and installation code. First launch downloads roughly 830 MB of installers from Google's Chrome package archive, OpenAI's desktop package archive, and the official GitHub CLI, CodexBar and Obsidian releases. The installer uses the versions and SHA-256 checksums recorded in [packages.env](desktop/runtime/packages.env). The Obsidian tarball runs without a FUSE mount.

| Path | Contents |
|---|---|
| `/data/home` | Desktop home, browser and extension settings, keyring, ChatGPT and Codex state, downloads, and vaults. |
| `/data/installers` | Verified vendor installers for the current package versions and the previous successful set, when available. Shared versions use one cached file. |

The desktop keyring unlocks automatically with a randomly generated, per-installation secret stored with the desktop user's private data. Backups of `/data` are sensitive because they can include keyring material, sign-ins and vaults. Website sessions still follow their own expiry and MFA rules.

At startup and every 24 hours while the container is running, the desktop permanently removes items that have been in its home Trash for more than 30 days. The retention clock starts when an item is moved to Trash. The container also uses `systemd-tmpfiles` to remove files that have been inactive in its `/tmp` for more than 10 days, with exclusions for display, browser session and sandbox runtime files. Vaults, Downloads and profiles in `/data/home` are outside the temporary directory.

After a successful vendor installation, the installer removes superseded cached archives while retaining the current and previous sets for offline reinstalls. An upgrade from `0.1.3` preserves its rollback set if all four archives are still cached and pass checksum verification.
