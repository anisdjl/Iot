# Inception-of-Things — Partie 1 : K3s et Vagrant

Deux machines virtuelles Debian créées par Vagrant (provider libvirt), qui forment **un seul cluster Kubernetes k3s** : un nœud *server* et un nœud *agent*.

| Machine | IP | Rôle k3s |
|---|---|---|
| `adjeliliS` | `192.168.56.110` | server (control-plane) |
| `adjeliliSW` | `192.168.56.111` | agent (worker) |

## Structure

```
p1/
├── Vagrantfile
├── scripts/
│   ├── server.sh    # installe k3s en mode server
│   └── worker.sh    # installe k3s en mode agent
└── confs/
```

## Principe

- Le `Vagrantfile` décrit les deux VM : box `debian/trixie64`, hostname, IP privée, CPU et RAM.
- À la **création** de chaque VM, Vagrant lance son script (*provisioning*).
- `server.sh` installe k3s en mode server avec un token choisi. Le server crée le cluster.
- `worker.sh` installe k3s en mode agent avec l'URL du server (`https://192.168.56.110:6443`) et **le même token** : l'agent rejoint le cluster.
- Chaque VM devient un **nœud** du cluster. Le cluster est une notion logique, pas une machine.

### Réseaux

| Interface | Réseau | Usage |
|---|---|---|
| `eth0` | `vagrant-libvirt` (`192.168.121.x`) | SSH de Vagrant |
| `eth1` | privé (`192.168.56.x`) | communication entre les nœuds |

k3s est donc forcé sur `eth1` : `--node-ip`, `--advertise-address` (server) et `--flannel-iface=eth1`.

## Prérequis

- Linux x86_64 avec virtualisation (`/dev/kvm` présent). Dans une VM : virtualisation imbriquée activée.
- Vagrant, le plugin `vagrant-libvirt`, libvirt et QEMU/KVM.
- Dossier synchronisé désactivé dans le Vagrantfile (`config.vm.synced_folder ".", "/vagrant", disabled: true`) pour éviter le blocage NFS.

## Utilisation

```bash
cd p1
vagrant up --no-parallel      # le server doit finir avant l'agent
vagrant status
vagrant ssh adjeliliS
kubectl get nodes -o wide
```

Résultat attendu :

```
NAME         STATUS   ROLES           INTERNAL-IP
adjelilis    Ready    control-plane   192.168.56.110
adjelilisw   Ready    <none>          192.168.56.111
```

(k3s met les noms de nœuds en minuscules.)

`kubectl` ne fonctionne que sur le server : le kubeconfig n'existe pas sur l'agent.

### Commandes utiles

| Commande | Effet |
|---|---|
| `vagrant halt` | éteint les VM |
| `vagrant provision` | rejoue les scripts sans recréer |
| `vagrant destroy -f` | supprime les VM |
| `virsh -c qemu:///system list --all` | VM vues par libvirt |
| `journalctl -u k3s` | logs du server (dans la VM S) |
| `journalctl -u k3s-agent` | logs de l'agent (dans la VM SW) |
| `curl -sk https://192.168.56.110:6443/ping` | répond `pong` si le server est prêt |

CPU, RAM, hostname et réseau sont figés à la création : les modifier demande `vagrant destroy -f` puis `vagrant up`. Le dossier `.vagrant/` est ignoré par git.

## Environnement de travail

Le projet se fait dans une VM hôte (Fedora, x86_64) lancée avec **QEMU/KVM** en ligne de commande. VirtualBox avec virtualisation imbriquée a été abandonné car instable. Une VM est un fichier disque plus une commande : relancer la même commande redémarre la même VM.

## Problèmes rencontrés

| # | Symptôme | Cause | Solution |
|---|---|---|---|
| 1 | `No image virtual size specified for box` (Mac arm64) | taille de disque absente de la box | ajouter `virtual_size` au `metadata.json` |
| 2 | `ACPI requires UEFI` (arm64) | firmware manquant | charger le firmware UEFI aarch64 |
| 3 | `ps2 is not supported` (arm64) | périphériques non supportés | entrée et vidéo en `virtio` |
| 4 | SSH muet, Mac en surchauffe | imbriqué arm64 trop lourd | passage au PC x86_64 |
| 5 | `/dev/kvm` absent, `vmx` = 0 | imbriqué désactivé | activer VT-x imbriqué |
| 6 | erreurs de Vagrantfile | virgule oubliée, `sm.provider` au lieu de `sw.vm.provider` | corriger la syntaxe |
| 7 | `Mounting NFS shared folders...` bloqué | dossier synchronisé inutile | le désactiver |
| 8 | hostname `trixie`, pas d'IP `192.168.56.x` | ancien Vagrantfile | `destroy` puis `up` |
| 9 | `Name p1_adjeliliS ... already taken` | `.vagrant/` désynchronisé de libvirt | `virsh destroy` + `undefine --remove-all-storage`, `rm -rf .vagrant`, `vagrant up` |
| 10 | VM hôte qui plante, VM figées | oops noyau `kvm_intel` avec VirtualBox imbriqué | paravirtualisation KVM, moins de CPU, `--no-parallel`, `destroy`+`up` plutôt que `reload` |
| 11 | bloqué à `Waiting for domain to get an IP address` | VM gelée | `Ctrl+C`, relancer |
| 12 | bloqué à `Configuring and enabling network interfaces` | VM gelée | `Ctrl+C`, `destroy`, `up` |
| 13 | worker bloqué à `Starting k3s-agent` | l'agent attend le server (service *notify*) | `vagrant up --no-parallel` |
| 14 | `k3s.service failed`, `SIGSEGV`, `huff0.decompress4x_main_loop_bmi2` | CPU virtuel annonçant BMI2, mal géré en imbriqué sous VirtualBox | résolu en passant à QEMU/KVM (`-cpu host`) |
| 15 | le worker ne rejoint pas | token différent entre les deux scripts | même `TOKEN=` des deux côtés |
| 16 | ressources différentes de celles voulues | Vagrantfile non à jour ou VM déjà créée | `grep -E "cpus\|memory" Vagrantfile`, recréer |
| 17 | `journalctl -u k3s` : `No entries` | commande tapée sur l'hôte | `vagrant ssh adjeliliS` d'abord |
| 18 | virt-manager : `Permission denied` sur le qcow2 | disque sur NFS, SELinux Enforcing, session libvirt | lancer `qemu-system-x86_64` directement |
| 19 | gels, oops noyau, crash k3s | VirtualBox imbriqué instable | QEMU/KVM avec `-cpu host` |
| 20 | server `NotReady`, `/ping` en timeout | 1 CPU / 1 Go insuffisants | 2 CPU / 2 Go par VM |

À noter : `Machine already provisioned` est normal (les scripts ne rejouent pas sans `vagrant provision`).

## Ressources

Actuellement 2 CPU et 2048 Mo par VM : en dessous, le server restait `NotReady`. Piste pour se rapprocher du minimum demandé : alléger k3s (désactiver Traefik, metrics-server).
