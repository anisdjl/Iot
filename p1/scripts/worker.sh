#!/bin/bash
set -e

MASTER_IP=$1

until [ -s /vagrant/token ]; do
    sleep 2
done

TOKEN=$(cat /vagrant/token)
apt-get update && apt-get install -y curl
curl -sfL https://get.k3s.io | K3S_URL=https://$MASTER_IP:6443 K3S_TOKEN=$TOKEN sh -
