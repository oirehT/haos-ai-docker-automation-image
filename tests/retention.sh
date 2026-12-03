#!/bin/bash
set -euo pipefail

retain_installers=${1:?Path to retain-installers}
tmpfiles_config=${2:?Path to tmpfiles.conf}
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT

# Use the shipped rule with a shorter age in an isolated root so real access,
# modification and change timestamps can all pass the age threshold.
root="$scratch/root"
mkdir -p "$root/tmp/.X11-unix" "$root/tmp/newroot" "$root/tmp/.chromium" "$root/data/home"
touch "$root/tmp/stale" "$root/tmp/.X11-unix/socket" "$root/tmp/.X0-lock" \
    "$root/tmp/newroot/active" "$root/tmp/.chromium/stale" "$root/data/home/persistent"
ln -s cookie "$root/tmp/.chromium/SingletonCookie"
sleep 4
touch "$root/tmp/recent"
sed 's/ 10d$/ 3s/' "$tmpfiles_config" | systemd-tmpfiles --root="$root" --clean -
test ! -e "$root/tmp/stale"
test -f "$root/tmp/recent"
test -f "$root/tmp/.X11-unix/socket"
test -f "$root/tmp/.X0-lock"
test -f "$root/tmp/newroot/active"
test -L "$root/tmp/.chromium/SingletonCookie"
test ! -e "$root/tmp/.chromium/stale"
test -f "$root/data/home/persistent"

cache="$scratch/installers"
manifest="$scratch/legacy.sha256"
legacy=chatgpt_26.1.1_arm64.deb
first=chatgpt_26.1.2_arm64.deb
second=chatgpt_26.1.3_arm64.deb
shared=gh_2.106.0_linux_arm64.deb
obsolete=chatgpt_26.1.0_arm64.deb
mkdir "$cache"
touch "$cache/$legacy" "$cache/$first" "$cache/$shared" "$cache/$obsolete" \
    "$cache/$obsolete.partial" "$cache/my-backup.deb"
ln -s "$cache/my-backup.deb" "$cache/chatgpt_25.1.1_arm64.deb"
(cd "$cache" && sha256sum "$legacy" "$shared") > "$manifest"

bash "$retain_installers" "$cache" "$manifest" "$first" "$shared"
test -f "$cache/$legacy"
test -f "$cache/$first"
test ! -e "$cache/$obsolete"
test ! -e "$cache/$obsolete.partial"
test -f "$cache/my-backup.deb"
test -L "$cache/chatgpt_25.1.1_arm64.deb"

before=$(cat "$cache/.retained-sets")
bash "$retain_installers" "$cache" "$manifest" "$second" "$shared"
test "$(cat "$cache/.retained-sets")" = "$before"
test -f "$cache/$legacy"
test -f "$cache/$first"

touch "$cache/$second"
bash "$retain_installers" "$cache" "$manifest" "$second" "$shared"
bash "$retain_installers" "$cache" "$manifest" "$second" "$shared"
test ! -e "$cache/$legacy"
test -f "$cache/$first"
test -f "$cache/$second"
test -f "$cache/$shared"

bash "$retain_installers" "$cache" "$manifest" "$first" "$shared"
test -f "$cache/$first"
test -f "$cache/$second"
test "$(sed -n '1p' "$cache/.retained-sets")" = "$first $shared"
test "$(sed -n '2p' "$cache/.retained-sets")" = "$second $shared"
echo 'Temporary file and installer cache retention passed.'
