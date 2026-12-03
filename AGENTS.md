# Maintainer guidance

## Image updates

When updating an image, review every image dependency and update it to the latest safe, stable version available for the supported platform. This includes the base image and its distribution packages, the applications installed on first launch, and tools copied from other images. Use the supported Ubuntu release's repositories for distribution packages.

Verify versions and ARM64 availability using official package indexes, release assets or registry manifests. Check upstream security advisories and release notes for issues that affect the chosen version. If the newest release has an applicable unresolved advisory, is incompatible, or cannot be verified, use the newest suitable safe version and report the reason.

Update checksums and image digests alongside their versions. Build with fresh base images and package indexes, then run the native ARM64 smoke test with the app's AppArmor profile before publishing.
