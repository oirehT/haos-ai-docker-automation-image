#!/bin/bash
set -euo pipefail

image=${1:?Usage: bash tests/smoke.sh IMAGE}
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
    # This matches Home Assistant Supervisor's seccomp configuration. The
    # graphical apps retain their own sandbox and run as a non-root user.
    docker run --detach --name "$container" --network "$desktop_network" "$@" \
        --security-opt seccomp=unconfined \
        --mount "type=volume,source=$volume,target=/data" "$image" >/dev/null
    wait_until_ready
}

test "$(docker image inspect --format '{{.Os}}/{{.Architecture}}' "$image")" = 'linux/arm64'
docker run --rm --entrypoint bash "$image" -ec \
    '! command -v google-chrome-stable && ! command -v chatgpt && ! command -v obsidian'
docker network create --subnet=172.30.32.0/24 "$network" >/dev/null
docker volume create "$volume" >/dev/null

start first "$network" --ip 172.30.32.3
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
docker rm -f "$container" >/dev/null
container=

start replacement none
desktop test -f /data/home/Vaults/first-launch
test "$(desktop timeout 15 secret-tool lookup purpose smoke-test)" = test-value
test "$(docker exec "$container" bash -c 'find /data/installers -maxdepth 1 -type f | wc -l')" -eq 3
echo "All three apps launched. Persistent vault, installer cache and keyring passed an offline container replacement."
