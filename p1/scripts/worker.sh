#!/bin/bash

set -e

TOKEN="e99ac4252ce5cfde2f5976198d88e2f7303c4edbe2eae5d0d3589556e2aec3c0"

IP="192.168.56.111"

command -v curl >/dev/null || { apt-get update && apt-get install -y curl; }

export K3S_URL="https://192.168.56.110:6443"

export K3S_TOKEN="$TOKEN"

export INSTALL_K3S_EXEC="agent --node-ip=$IP --flannel-iface=eth1"

curl -sfL https://get.k3s.io | sh - 