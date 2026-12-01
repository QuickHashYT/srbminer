#!/bin/bash

set -euo pipefail

REPO="doktor83/SRBMiner-Multi"
API="https://api.github.com/repos/${REPO}/releases"

echo "Checking for SRBMiner release..."

if [ "${SRB_VERSION:-latest}" = "latest" ]; then
    RELEASE=$(curl -fsSL --retry 3 "${API}/latest")
else
    RELEASE=$(curl -fsSL --retry 3 "${API}/tags/${SRB_VERSION}")
fi

VERSION=$(echo "$RELEASE" | jq -er '.tag_name')

DOWNLOAD_URL=$(echo "$RELEASE" | jq -er \
    '[.assets[] | select(.name | test("^SRBMiner-Multi-.*-Linux\\.tar\\.gz$"; "i"))][0].browser_download_url')

echo "SRBMiner version: ${VERSION}"
echo "Downloading miner..."

cd /opt/srbminer

curl -fL --retry 3 "$DOWNLOAD_URL" -o miner.tar.gz

echo "Extracting miner..."

tar -xzf miner.tar.gz
rm -f miner.tar.gz

MINER=$(find /opt/srbminer -type f -name "SRBMiner-MULTI" -print -quit)

if [ -z "$MINER" ]; then
    echo "ERROR: SRBMiner executable not found."
    exit 1
fi

chmod +x "$MINER"
cd "$(dirname "$MINER")"

echo "Starting SRBMiner ${VERSION}..."

echo "Checking GPU availability..."
nvidia-smi || true

echo "Checking miner dependencies..."
ldd ./SRBMiner-MULTI || true

echo "Number of launch arguments: $#"

echo "Launching miner..."

set +e
./SRBMiner-MULTI "$@"
EXIT_CODE=$?

echo "SRBMiner exited with code: $EXIT_CODE"

echo "Keeping container alive for diagnostics..."
sleep infinity

