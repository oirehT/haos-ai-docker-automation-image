#!/bin/bash
set -euo pipefail

image=${1:?Usage: bash tests/smoke.sh IMAGE [APPARMOR_PROFILE]}
profile=${2:-}
security_opts=(--security-opt seccomp=unconfined)
if [[ -n "$profile" ]]; then
    security_opts+=(--security-opt "apparmor=$profile")
fi
script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
name="haos-desktop-smoke-$$"
network="$name"
volume="$name"
container=

cleanup() {
    local status=$?
    if [[ -n "$container" ]]; then
        if ((status != 0)); then
            docker logs --tail 160 "$container" >&2 || true
        fi
        docker rm -f "$container" >/dev/null 2>&1 || true
    fi
    docker network rm "$network" >/dev/null 2>&1 || true
    docker volume rm "$volume" >/dev/null 2>&1 || true
}
trap cleanup EXIT

desktop() {
    docker exec -i --user desktop \
        -e HOME=/data/home -e DISPLAY=:0 \
        -e XDG_RUNTIME_DIR=/run/haos-desktop/user \
        -e XAUTHORITY=/run/haos-desktop/user/Xauthority \
        -e DBUS_SESSION_BUS_ADDRESS=unix:path=/run/haos-desktop/user/bus \
        "$container" "$@"
}

wait_until_ready() {
    local attempt
    for ((attempt = 0; attempt < 180; attempt++)); do
        if docker exec "$container" test -f /run/haos-desktop/apps.failed; then
            echo "Vendor installation failed." >&2
            return 1
        fi
        if docker exec "$container" test -f /run/haos-desktop/apps.ready && \
            docker exec "$container" test -f /run/haos-desktop/user/session.ready; then
            return
        fi
        sleep 3
    done
    echo "The desktop or vendor apps did not become ready." >&2
    return 1
}

start() {
    container="$name-$1"
    local desktop_network=$2
    shift 2
    # Match Home Assistant Supervisor's security options for the app.
    docker run --detach --name "$container" --network "$desktop_network" "$@" \
        "${security_opts[@]}" \
        --mount "type=volume,source=$volume,target=/data" "$image" >/dev/null
    wait_until_ready
}

test "$(docker image inspect --format '{{.Os}}/{{.Architecture}}' "$image")" = 'linux/arm64'
docker run --rm --entrypoint bash "$image" -ec \
    '! command -v google-chrome-stable && ! command -v chatgpt && ! command -v gh && ! command -v codexbar && ! command -v obsidian'
docker network create --subnet=172.30.32.0/24 "$network" >/dev/null
docker volume create "$volume" >/dev/null

start first "$network" --ip 172.30.32.3
desktop ssh -V
desktop gh --version
desktop codexbar --version
desktop uv --version
desktop uvx --version
docker exec -i "$container" bash -s -- /usr/local/lib/haos-desktop/retain-installers \
    /etc/haos-desktop/tmpfiles.conf < "$script_dir/retention.sh"
if [[ -n "$profile" ]]; then
    test "$(desktop cat /proc/self/attr/current)" = "$profile (enforce)"
    desktop bash -eu <<'SANDBOX_CHECK'
cd "$HOME"
probe=$(mktemp "$HOME/.codex-sandbox-probe.XXXXXX")
trap 'rm -f -- "$probe"' EXIT
printf 'baseline\n' > "$probe"

/usr/lib/chatgpt/resources/codex sandbox \
    -c 'shell_environment_policy.inherit="all"' \
    -c 'default_permissions="node_repl"' \
    -c 'permissions.node_repl={filesystem={":root"="read"}, network={enabled=false}}' \
    -- /bin/sh -eu -c '
        test -r /etc/os-release
        test "$(cat "$1")" = baseline
        if (printf changed >> "$1") 2>/dev/null; then
            echo "Codex allowed a write in the read-only sandbox." >&2
            exit 1
        fi
    ' sh "$probe"

test "$(cat "$probe")" = baseline
echo "Codex sandbox started and protected the test file from writes."
SANDBOX_CHECK
fi

for attempt in {1..30}; do
    windows="$(desktop xwininfo -root -tree 2>/dev/null || true)"
    if grep -qi 'google-chrome' <<< "$windows" && \
        grep -qi 'chatgpt' <<< "$windows" && grep -qi 'obsidian' <<< "$windows"; then
        break
    fi
    sleep 2
done
for app in google-chrome chatgpt obsidian; do
    if ! grep -qi "$app" <<< "$windows"; then
        printf 'No window found for %s.\n%s\n' "$app" "$windows" >&2
        exit 1
    fi
done

test "$(docker exec "$container" curl -s -o /dev/null -w '%{http_code}' http://127.0.0.1:8099/)" = 403
docker run --rm -i --network "$network" --ip 172.30.32.2 \
    --entrypoint python3 "$image" - "$container" < "$script_dir/ingress.py"

desktop touch /data/home/Vaults/first-launch
printf '%s' test-value | desktop secret-tool store --label="Desktop smoke test" purpose smoke-test
desktop bash -eu <<'TRASH_FIXTURES'
cd "$HOME/Downloads"
mkdir -- old-smoke-download recent-smoke-download live-smoke-download
touch -- old-smoke-download/file recent-smoke-download/file live-smoke-download/file
touch -d '45 days ago' -- recent-smoke-download/file recent-smoke-download
gio trash -- old-smoke-download recent-smoke-download
trash_dir="$HOME/.local/share/Trash"
test -f "$trash_dir/files/old-smoke-download/file"
test -f "$trash_dir/files/recent-smoke-download/file"
sed -i "s/^DeletionDate=.*/DeletionDate=$(date -d '31 days ago' +%FT%T)/" \
    "$trash_dir/info/old-smoke-download.trashinfo"
TRASH_FIXTURES
docker rm -f "$container" >/dev/null
container=

start replacement none
desktop gh --version
desktop codexbar --version
desktop test -f /data/home/Vaults/first-launch
test "$(desktop timeout 15 secret-tool lookup purpose smoke-test)" = test-value
desktop bash -eu <<'TRASH_CHECK'
trash_dir="$HOME/.local/share/Trash"
test ! -e "$trash_dir/files/old-smoke-download"
test ! -e "$trash_dir/info/old-smoke-download.trashinfo"
test -f "$trash_dir/files/recent-smoke-download/file"
test -f "$trash_dir/info/recent-smoke-download.trashinfo"
test -f "$HOME/Downloads/live-smoke-download/file"
TRASH_CHECK
docker exec "$container" test -s /data/installers/.retained-sets
test "$(docker exec "$container" bash -c 'find /data/installers -maxdepth 1 -type f ! -name ".*" | wc -l')" -eq 5
echo "The desktop apps, CLI tools, persistent vault, installer cache, keyring and file retention passed."
