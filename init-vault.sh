#!/bin/bash
# Jednorazowo: losowe hasło vaulta (w katalogu domowym, poza repo) i zaszyfrowany vault.yml
# z losowym hasłem bazy danych. Istniejących plików nie nadpisuje.
set -euo pipefail
cd "$(dirname "$0")"; source ./env.sh
PASS=~/.lab08_vault_pass; VAULT=inventory/group_vars/all/vault.yml
[ -f "$PASS" ] || (umask 077; openssl rand -base64 32 > "$PASS")
[ -f "$VAULT" ] || printf -- '---\nvault_db_password: "%s"\n' "$(openssl rand -hex 16)" \
    | ansible-vault encrypt --output "$VAULT"
head -1 "$VAULT"
