#!/bin/bash
set -e

if  command -v dockerd >/dev/null 2>&1; then
    echo "[INFO] Docker already installed"
else
    echo "[INFO] installing docker"
    sudo dnf install -y moby-engine
fi

sudo systemctl enable --now docker
sudo usermod -aG docker "$USER"

sudo dnf install -y kubectl

if ! command -v k3d >/dev/null 2>&1; then
    echo "[INFO] installing k3d"
    curl -fsSL https://raw.githubusercontent.com/k3d-io/k3d/main/install.sh | bash
fi