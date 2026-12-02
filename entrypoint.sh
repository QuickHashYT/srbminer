#!/bin/bash
set -euo pipefail

REPO="doktor83/SRBMiner-Multi"
API="https://api.github.com/repos/${REPO}/releases"
BASE="/opt/srbminer"
CACHE="$BASE/cache"
REQUESTED="${SRB_VERSION:-latest}"

mkdir -p "$CACHE"

echo "Checking for SRBMiner release..."

if [ "$REQUESTED" = "latest" ]; then
    URL="${API}/latest"
else
    URL="${API}/tags/${REQUESTED}"
fi

if RELEASE=$(curl -fsSL --connect-timeout 15 --max-time 30 "$URL"); then

    VERSION=$(echo "$RELEASE" | jq -er '.tag_name')

    DOWNLOAD_URL=$(echo "$RELEASE" | jq -er \
        '[.assets[] | select(.name | test("^SRBMiner-Multi-.*-Linux\\.tar\\.gz$"; "i"))][0].browser_download_url')

    TARGET="$CACHE/$VERSION"

    echo "Latest requested version: $VERSION"

    if [ ! -f "$TARGET/.ready" ]; then
        echo "Downloading SRBMiner $VERSION..."

        mkdir -p "$TARGET"

        curl -fL --retry 3 "$DOWNLOAD_URL" \
            -o "$TARGET/miner.tar.gz"

        tar -xzf "$TARGET/miner.tar.gz" -C "$TARGET"
        rm -f "$TARGET/miner.tar.gz"

        MINER=$(find "$TARGET" -type f \
            -name "SRBMiner-MULTI" -print -quit)

        test -n "$MINER"
        chmod +x "$MINER"
        touch "$TARGET/.ready"
    else
        echo "Using cached SRBMiner $VERSION"
    fi

    echo "$VERSION" > "$CACHE/current_version"

else
    echo "WARNING: GitHub API unavailable."

    if [ ! -f "$CACHE/current_version" ]; then
        echo "ERROR: No cached miner available."
        sleep 300
        exit 1
    fi

    VERSION=$(cat "$CACHE/current_version")
    TARGET="$CACHE/$VERSION"

    echo "Using cached version: $VERSION"
fi

MINER=$(find "$TARGET" -type f \
    -name "SRBMiner-MULTI" -print -quit)

if [ -z "$MINER" ]; then
    echo "ERROR: Miner executable not found."
    exit 1
fi

chmod +x "$MINER"
cd "$(dirname "$MINER")"

while true; do
    echo "Starting SRBMiner $VERSION..."

    set +e
    ./SRBMiner-MULTI "$@"
    EXIT_CODE=$?
    set -e

    echo "SRBMiner exited with code: $EXIT_CODE"
    echo "Restarting miner in 60 seconds..."

    sleep 60
done
