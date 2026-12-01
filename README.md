# HAOS AI Automation Desktop

An Ubuntu 24.04 LTS ARM64 desktop for Home Assistant OS. It runs XFCE, Google Chrome Stable, the ChatGPT desktop app with Codex, and Obsidian Desktop in one virtual session. Open the desktop in Home Assistant through Ingress. The session keeps running when you close the viewer.

## Install on Home Assistant OS

1. In Home Assistant, open **Settings → Apps → Install app → ⋮ → Repositories**. Add the URL of this GitHub repository.
2. Install **AI Automation Desktop**, then select **Start** and **Open Web UI**. Leave **Start on boot** enabled for desktop schedules.
3. On the first start, allow time for roughly 775 MB of vendor downloads. The app log reports when Chrome, ChatGPT, GitHub CLI and Obsidian are installed. If setup fails, correct the cause shown in the log and restart the app to retry. Already verified downloads are reused.
4. Sign in to Chrome and the websites you want to use, then install your Chrome extensions. Sign in to ChatGPT Desktop and use its browser extension setup to confirm Chrome is connected. Open or create your Obsidian vault under `~/Vaults`. Configure Obsidian Sync and enable the desktop CLI if your task needs them.
5. Test a local Codex schedule in the folder it should use. Close the remote desktop viewer and check the result after the schedule runs. Test an update before enabling **Auto update** on a machine that runs unattended jobs.

Home Assistant administrator access controls the desktop. The app uses Ingress without publishing a VNC port on the host. Anyone with access to the desktop can interact with its signed-in applications.

Home Assistant applies the app's [AppArmor profile](desktop/apparmor.txt) when it creates the container. The profile permits the mount operations Bubblewrap needs to start the Codex sandbox and runs in enforcing mode. Updating the installed app applies the new profile and retains its persistent `/data`.

The image includes Ubuntu's OpenSSH client for outbound connections from desktop automations. SSH configuration and known hosts in `~/.ssh` persist with the desktop user's home. When the Home Assistant Tailscale app provides a route and MagicDNS resolution, `ssh` can use that connection to reach other tailnet devices.

The first-run installer makes `gh` available on the desktop's default `PATH`. If an automation needs authenticated GitHub access, run `gh auth login --web` once from the desktop terminal. The desktop user's GitHub CLI configuration and keyring are persistent.

## Downloads and persistent state

The public image contains Ubuntu, XFCE, noVNC, and the startup and installation code. On launch it installs the versions recorded in [packages.env](desktop/runtime/packages.env) from Google's Chrome package archive, OpenAI's desktop package archive, and the official GitHub CLI and Obsidian releases. Each download is checked against its pinned SHA-256 before use. The Obsidian tarball runs without a FUSE mount.

| Path | Contents |
|---|---|
| `/data/home` | Desktop home, browser and extension settings, keyring, ChatGPT and Codex state, downloads, and vaults. |
| `/data/installers` | Verified vendor installer cache. Reused if HAOS recreates the container with the same package versions. |

The desktop keyring unlocks automatically with a randomly generated, per-installation secret stored with the desktop user's private data. Treat backups of `/data` as sensitive. They can include the keyring material, sign-ins, and vault. Website sessions still follow their own expiry and MFA rules.

## Build and release

```sh
docker buildx build --platform linux/arm64 --load -t haos-ai-automation-desktop:dev desktop
bash tests/smoke.sh haos-ai-automation-desktop:dev
```

Run the smoke test on a native ARM64 Docker host. It checks first-run installation, the three graphical windows, GitHub CLI, the SSH client, Ingress access and WebSocket proxying, and restoration from the same data volume in a replacement container without internet access. Account sign-in, scheduled browser access and Obsidian Sync require an actual HAOS pilot.

The GitHub workflow builds on native ARM64 and runs the smoke test with the app's AppArmor profile loaded. It also checks that the bundled Codex CLI can start its read-only sandbox and that an attempted write is blocked. To run that check locally on an ARM64 host with AppArmor enabled, load `desktop/apparmor.txt` with `sudo apparmor_parser --replace desktop/apparmor.txt` and pass `ai_automation_desktop` as the second argument to `tests/smoke.sh`.

To release, tag a tested commit with the exact version in [the app manifest](desktop/config.yaml), for example `0.1.1`. The workflow publishes that tag to GHCR after the test passes. Set the registry package visibility to **Public** on its first publication. For subsequent releases, publish the image from the tagged candidate before advancing the app repository's default branch to advertise the new manifest version. Use a new version for every release.
