#!/bin/bash
# Hosty docelowe jako kontenery (Docker w Ubuntu/WSL2).
# Użycie: ./hosts.sh up | down | status
set -euo pipefail
cd "$(dirname "$0")"
NET=lab08; IMAGE=lab08-host; KEY=~/.ssh/lab08_ed25519
# nazwa:IP:port na komputerze (do przeglądarki)
HOSTS=(web1:10.88.8.11:8181 web2:10.88.8.12:8182 db1:10.88.8.21:)

up() {
    mkdir -p -m 700 ~/.ssh
    [ -f "$KEY" ] || ssh-keygen -q -t ed25519 -N '' -C lab08-ansible -f "$KEY"
    docker build -q -t $IMAGE --build-arg SSH_PUBLIC_KEY="$(cat $KEY.pub)" . >/dev/null
    docker network inspect $NET >/dev/null 2>&1 || docker network create --subnet 10.88.8.0/24 $NET >/dev/null
    for h in "${HOSTS[@]}"; do
        IFS=: read -r name ip port <<< "$h"
        if docker container inspect "lab08-$name" >/dev/null 2>&1; then
            docker start "lab08-$name" >/dev/null
        else
            # systemd potrzebuje własnych cgroups i /run w pamięci (stąd --privileged; tylko do celów labu)
            docker run -d --name "lab08-$name" --hostname "$name" --network $NET --ip "$ip" \
                ${port:+-p $port:5000} --privileged --cgroupns private \
                --tmpfs /run --tmpfs /run/lock $IMAGE >/dev/null
        fi
    done
    # zapamiętaj klucze hostów, żeby SSH weryfikował, z kim się łączy
    for h in "${HOSTS[@]}"; do
        IFS=: read -r name ip _ <<< "$h"
        for _ in $(seq 20); do ssh-keyscan -t ed25519 "$ip" 2>/dev/null | grep . && break; sleep 1; done
    done > ~/.ssh/known_hosts_lab08
    status
}
down()   { for h in "${HOSTS[@]}"; do docker rm -f "lab08-${h%%:*}"; done; docker network rm $NET; }
status() { docker ps -a --filter name=lab08- --format 'table {{.Names}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}'; }

case "${1:-}" in up|down|status) "$1" ;; *) echo "Użycie: $0 up|down|status"; exit 1 ;; esac
