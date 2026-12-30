# Changelog

## 0.1.8

- Updated ChatGPT to `26.1218.102019`.
- Updated CodexBar to `0.88.3`. Cost reports now include compressed Codex sessions again.
- Applied Ubuntu 24.04 security fixes for the GNU C Library, Expat, SQLite and cryptsetup, plus a correction to an earlier curl security fix.
- Ubuntu has deferred fixes for separate issues in Expat ([CVE-2025-66382](https://ubuntu.com/security/CVE-2025-66382)) and the GNU C Library ([CVE-2026-121757](https://ubuntu.com/security/CVE-2026-121757) and [CVE-2026-145112](https://ubuntu.com/security/CVE-2026-145112)).

## 0.1.7

- Refreshed the Ubuntu 24.04 base image and its security updates.
- Updated `uv` and `uvx` to `0.14.0`.
- Updated Google Chrome Stable to `159.0.8154.112-1`.
- Updated ChatGPT to `26.1218.42203`.
- Updated CodexBar to `0.88.0`.
- Updated GitHub CLI (`gh`) to `2.108.0`, including two security fixes.
- Updated Obsidian to `1.16.2`.

## 0.1.6

- Updated `uv` to `0.13.15`.
- Updated Google Chrome Stable to `159.0.8154.107-1`.
- Updated ChatGPT to `26.1212.32238`.
- Updated CodexBar to `0.87.0`.
- Updated GitHub CLI (`gh`) to `2.107.0`.

## 0.1.5

- Pinned the `ubuntu:24.04` base image by digest and upgraded Ubuntu base packages during image builds.
- Updated `uv` to `0.13.13`.
- Updated Google Chrome Stable to `159.0.8154.58-1`.
- Updated ChatGPT to `26.1204.51411`.
- Updated GitHub CLI (`gh`) to `2.106.1`.

## 0.1.4

- Added automatic cleanup for Trash items older than 30 days and inactive `/tmp` files older than 10 days.
- Added installer cache retention in `/data/installers` to keep the current and previous successful installer sets (plus the `0.1.3` set when upgrading from `0.1.3`).
- Added `uv` and `uvx` (`0.13.12`) and CodexBar (`0.85.0`).
- Updated Google Chrome Stable to `158.0.8127.107-1` and ChatGPT to `26.1123.101703`.

## 0.1.3

- Added GitHub CLI (`gh` `2.106.0`) installation on first launch.

## 0.1.2

- Added the OpenSSH client (`ssh`) to the desktop image.

## 0.1.1

- Added a custom enforcing AppArmor profile (`apparmor.txt`) so the Codex sandbox can run on Home Assistant OS.

## 0.1.0

- Initial release of AI Automation Desktop on Ubuntu 24.04 LTS (ARM64) with XFCE, noVNC over Home Assistant Ingress, persistent `/data/home` storage and desktop keyring, and first-launch installation of Google Chrome Stable (`158.0.8127.88-1`), ChatGPT (`26.1120.50957`) and Obsidian (`1.15.1`).
