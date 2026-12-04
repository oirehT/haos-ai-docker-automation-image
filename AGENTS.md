# Repository guidance

## Install and configure on Home Assistant OS

1. In Home Assistant, open **Settings → Apps → Install app → ⋮ → Repositories** and add the URL of this GitHub repository.
2. Install **AI Automation Desktop**, then select **Start** and **Open Web UI**. Leave **Start on boot** enabled if you use desktop schedules.
3. Allow time for roughly 830 MB of first-run downloads. The app log reports when Chrome, ChatGPT, GitHub CLI, CodexBar and Obsidian are installed. If setup fails, address the error in the log and restart the app to retry. The installer reuses verified downloads.
4. Sign in to Chrome and the sites you use, then install any required Chrome extensions. Sign in to ChatGPT Desktop and connect Chrome through its browser extension setup. Open or create an Obsidian vault under `~/Vaults`, and configure Obsidian Sync or enable the desktop CLI if needed.

For authenticated GitHub access, run `gh auth login --web` once from the desktop terminal. To view Codex usage and weekly Pace when available, run `codexbar usage --provider codex --no-color`.

## Image updates

When updating an image, review every image dependency and update it to the latest safe, stable version available for the supported platform. This includes the base image and its distribution packages, the applications installed on first launch, and tools copied from other images. Use the supported Ubuntu release's repositories for distribution packages.

Verify versions and ARM64 availability using official package indexes, release assets or registry manifests. Check upstream security advisories and release notes for issues that affect the chosen version. If the newest release has an applicable unresolved advisory, is incompatible, or cannot be verified, use the newest suitable safe version and report the reason.

Update checksums and image digests alongside their versions. Build with fresh base images and package indexes, then run the native ARM64 smoke test with the app's AppArmor profile before publishing.

## Build and smoke-test locally

Run the full smoke test on a native ARM64 Docker test host with AppArmor enabled and permission to load the app profile. From the repository root, build and test the candidate with the same profile used by GitHub Actions.

```sh
(
    set -e
    docker buildx build --pull --platform linux/arm64 --load -t haos-ai-automation-desktop:dev desktop
    sudo apparmor_parser --replace --skip-read-cache desktop/apparmor.txt
    trap 'sudo apparmor_parser --remove desktop/apparmor.txt' EXIT
    bash tests/smoke.sh haos-ai-automation-desktop:dev ai_automation_desktop
)
```

The smoke test covers first-run installation, the three desktop windows, GitHub CLI, CodexBar, `uv`, SSH, Ingress and WebSocket proxying. It also checks offline replacement with the same data volume, Trash retention by deletion date, temporary directory exclusions, installer cache rotation and the Codex sandbox's ability to run read-only commands and block writes.

## Publish a release

1. Prepare the release on a branch from `main`. Set an unused `X.Y.Z` version in [`desktop/config.yaml`](desktop/config.yaml), commit the candidate and push the branch. Open a PR into `main` and leave it open during validation and publication.
2. Run the [`ARM64 desktop image` workflow](.github/workflows/image.yaml) on the candidate branch with `gh workflow run image.yaml --ref <candidate-branch>`. Confirm that the native build and AppArmor smoke test passed, and record the tested commit SHA. This run keeps its image on the runner.
3. Use the manifest version verbatim as the Git tag on that exact commit, then push only that tag. The tag run rebuilds, runs the same smoke test and pushes the tested image to `ghcr.io/oireht/haos-ai-docker-automation-image:X.Y.Z`. Wait for **Publish tested image** to succeed, set the package visibility to **Public** on first publication, and verify that the ARM64 tag is publicly pullable.
4. Merge the PR only after the GHCR image is available and the proposed merge matches the tested release files. If those files have changed, validate the revised candidate and use a fresh version if the original image has already been published. The merge advertises the new version to Home Assistant, which can then pull the image automatically when auto-update is enabled.
