# AI Automation Desktop for Home Assistant OS

AI Automation Desktop runs Chrome, ChatGPT with Codex, and Obsidian on your Home Assistant device. You open the desktop in a browser tab. When you close the tab, your apps stay open and scheduled tasks can carry on. Open it again and you’ll find the same session.

The desktop uses XFCE on Ubuntu 24.04 LTS. It runs on ARM64 devices, including Raspberry Pis running the 64-bit version of Home Assistant OS.

## Install the app

1. In Home Assistant, go to **Settings → Apps → Install app**. Open the menu in the top right and choose **Repositories**.
2. Add `https://github.com/oirehT/haos-ai-docker-automation-image`. Then find **AI Automation Desktop** in the app store and install it.
3. Select **Start**, then **Open Web UI**. If you use scheduled tasks, leave **Start on boot** enabled so the desktop starts again when Home Assistant OS boots.

The first time you start the desktop, it downloads about 830 MB to install Google Chrome Stable, ChatGPT, GitHub CLI, CodexBar and Obsidian. You can follow the installation in the Home Assistant app log. When it finishes, Chrome, ChatGPT and Obsidian open on the desktop.

If setup fails, check the app log for the error. After you fix the cause, restart the app to try again. The installer will reuse any downloads it has already verified.

## Set up your workspace

Sign in to Chrome and the websites you want to use, then install any extensions you need. If you want ChatGPT to work with Chrome, sign in to the ChatGPT desktop app and follow its instructions for connecting the browser extension.

In Obsidian, open or create a vault under `~/Vaults`. If you use Obsidian Sync, set it up for that vault. You can also enable Obsidian’s command-line interface if your automations need it.

### Using the terminal

- To sign in to GitHub CLI, run `gh auth login --web`. Your credentials carry over when you update the app.
- To see Codex usage for your account, run `codexbar usage --provider codex --no-color`. The output includes weekly Pace when that figure is available.
- For Python projects, use `uv` to manage a project or `uvx` to run a tool.
- To connect to another machine, use `ssh`. The desktop keeps your SSH settings and known hosts in `~/.ssh`. You can connect by tailnet name if the Home Assistant Tailscale app routes traffic to that machine and MagicDNS resolves its name.

## Who can use the desktop?

Home Assistant administrators can open the desktop through **Open Web UI**. Everyone who opens it shares the same session and can use any accounts signed in there. Home Assistant handles the connection through Ingress, so you do not need to expose a VNC port on the host.

Home Assistant also applies the app’s AppArmor profile each time it creates the container, including during an update. The profile runs in enforcing mode and allows Bubblewrap to make the mounts it needs to start the Codex sandbox. [AppArmor profile](desktop/apparmor.txt)

## What survives an update?

Your home directory (`/data/home`) stays in place when you update the app. It holds your downloads, vaults, Chrome profile and extensions, as well as your ChatGPT and Codex data. Your saved sign-ins carry over, although websites may still ask you to sign in again or complete multifactor authentication.

Keep backups of `/data` private. Along with your vaults and saved sign-ins, they can contain the secret that unlocks your desktop keyring. The app generates this secret for each installation and uses it to unlock the keyring at startup.

The app also saves its installers in `/data/installers`. If Home Assistant replaces the container, the desktop can use these files to reinstall the same app versions offline.

## When are files deleted?

The desktop checks its Trash at startup and every 24 hours while the app is running. It permanently deletes items that have been in the Trash for more than 30 days. The 30 days start when you move the item to the Trash, even if the file itself is much older.

On the same schedule, `systemd-tmpfiles` cleans up files in the container’s `/tmp` directory after more than 10 days of inactivity. It skips files that the display, browser session and sandbox need. Your vaults, downloads and profiles are in your home directory, outside the area this cleanup covers.

## What goes into the image?

Ubuntu, XFCE, the noVNC browser viewer and `uv` come with the image. On first launch, the installer downloads Chrome and ChatGPT from Google and OpenAI’s package archives. It gets GitHub CLI, CodexBar and Obsidian from their official GitHub releases. It verifies each download against the SHA-256 checksum for that version and unpacks Obsidian so it can run without a FUSE mount. [Package versions and checksums](desktop/runtime/packages.env)

After a successful installation, the app keeps the installers it just used and those from the previous successful installation. It removes older versions and stores just one copy of any installer the two sets share. If you upgrade from `0.1.3`, it can keep that version’s installers too, provided all four are still in the cache and their checksums match.
