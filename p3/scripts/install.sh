set -e

sudo dnf install --allowerasing moby-engine docker-compose
sudo systemctl enable --now docker
sudo usermod -aG docker "$USER"

if ! command -v k3d 2>/dev/null; then
    curl -s https://raw.githubusercontent.com/k3d-io/k3d/main/install.sh | bash
fi
