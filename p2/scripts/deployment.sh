# pour initialiser et donner les fichiers de config via l'api
#!/bin/bash
set -e # permet au script de stopper au premier crash / erreur/ bug

apt-get update && apt-get install -y curl
curl -sfL https://get.k3s.io | sh -

sudo mkdir -p /home/vagrant/.kube
sudo cp /etc/rancher/k3s/k3s.yaml /home/vagrant/.kube/config
sudo chown -R vagrant:vagrant /home/vagrant/.kube

cp /var/lib/rancher/k3s/server/node-token /vagrant/token

until kubectl get nodes 2>/dev/null | grep -qi '\bready\b'; do
    echo "waiting for the node to launch"
    sleep 2
done

kubectl apply -f /vagrant/confs/.
