#!/bin/bash
set -e # permet au script de stopper au premier crash / erreur/ bug

TOKEN="e99ac4252ce5cfde2f5976198d88e2f7303c4edbe2eae5d0d3589556e2aec3c0"
IP="192.168.56.110"

command -v curl >/dev/null || { apt-get update && apt-get install -y curl; }

export K3S_TOKEN="$TOKEN"
export INSTALL_K3S_EXEC="server --node-ip=$IP --advertise-address=$IP --flannel-iface=eth1 --write-kubeconfig-mode=644"

curl -sfL https://get.k3s.io | sh -

until kubectl get nodes 2>/dev/null | grep -q '\bReady\b'; do
    echo "[INFO] Waiting for the node to launch"
    sleep 2
done

# kubectl apply -f /vagrant/confs/app1.yaml