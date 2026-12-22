# Repository guidance

## Install and configure the desktop

Follow the [installation and setup instructions in the README](README.md#install-the-app) to install the Home Assistant app, connect your accounts and set up an Obsidian vault. The README also lists the terminal commands for signing in to GitHub and checking Codex usage.

## Update the image

For each image update, review the base image, its Ubuntu packages, the apps the desktop downloads on first launch and the tools copied from other images. Update each dependency to the latest safe, stable version that supports ARM64. Use the supported Ubuntu release’s own repositories for distribution packages.

Confirm the version and ARM64 availability in the official package index, release assets or registry manifest. Read the upstream release notes and security advisories. If the latest release is incompatible, has an unresolved advisory that applies here, or cannot be verified, choose the newest safe version you can verify and explain why.

Update the checksums and image digests when you change the versions they refer to. Before publishing, build with fresh base images and package indexes, then test the image with the app’s AppArmor profile.

## Build and test locally

Use a native ARM64 Docker host with AppArmor enabled. You will need permission to load the profile. Run this from the repository root to test with the same profile that GitHub Actions uses.

```sh
(
    set -e
    docker buildx build --pull --platform linux/arm64 --load -t haos-ai-automation-desktop:dev desktop
    sudo apparmor_parser --replace --skip-read-cache desktop/apparmor.txt
    trap 'sudo apparmor_parser --remove desktop/apparmor.txt' EXIT
    bash tests/smoke.sh haos-ai-automation-desktop:dev ai_automation_desktop
)
```

The smoke test starts a new desktop and checks that Chrome, ChatGPT and Obsidian open. It checks the command-line tools (GitHub CLI, CodexBar, `uv`, `uvx` and SSH) and the viewer’s WebSocket connection through Ingress. It also checks that the Codex sandbox can read a test file and blocks an attempt to write to it.

The test then replaces the container and starts the new one offline with the same data volume. It checks that the desktop starts from the cached installers, that a file saved in the vault is still there and that the keyring returns a secret saved during the first run. The cleanup checks cover how long items stay in the Trash, which temporary files are exempt and which installers stay in the cache.

## Publish a release

1. Create a branch from `main`, set an unused `X.Y.Z` version in the app manifest and add a matching `## X.Y.Z` section at the top of the app changelog with nothing else on the heading line so Home Assistant extracts the release notes cleanly. Commit the release, push the branch and open a pull request into `main`. Keep it open until the image is publicly available. [App manifest](desktop/config.yaml) [App changelog](desktop/CHANGELOG.md)
2. Run `gh workflow run image.yaml --ref <candidate-branch>` with your branch name. Wait for the native ARM64 build and the AppArmor smoke test to pass, then record the commit SHA they tested. The image from this run stays on the runner. [ARM64 desktop image workflow](.github/workflows/image.yaml)
3. Tag that exact commit with the version from the manifest. Use the plain version number with no `v` prefix. Push only that tag. This triggers a fresh build and smoke test. If both pass, the workflow publishes the image to `ghcr.io/oireht/haos-ai-docker-automation-image:X.Y.Z`.
4. Wait for **Publish tested image** to succeed. On the first release, set the package visibility to **Public**. For every release, verify that you can pull the ARM64 image by its version tag without signing in.
5. Before merging, check that the release files in the proposed merge match the files you tested. If they have changed, validate the revised candidate. Use a fresh version if the original image has already been published. Once the files match and the image is available, merge the pull request. Home Assistant will then see the new version and can pull it automatically if auto-update is enabled.
