# Lab 8 – Automatyzacja konfiguracji hostów (Ansible)

Mykola Koval, 22887. Playbook instaluje na czystych serwerach Ubuntu bazę PostgreSQL oraz aplikację
Flask `notes-app` i uruchamia ją jako usługę systemd z rotacją logów i monitoringiem.

```
Windows 11
└─ WSL2 Ubuntu 24.04  = maszyna sterująca (Ansible w ~/ansible-venv)
   │  SSH (klucz ed25519) + sudo
   ├─ web1  10.88.8.11  notes-app :5000  → http://localhost:8181
   ├─ web2  10.88.8.12  notes-app :5000  → http://localhost:8182
   └─ db1   10.88.8.21  PostgreSQL 16 (dostęp tylko z web1 i web2)
```

Hosty docelowe to kontenery Dockera z systemd i SSH, które z punktu widzenia Ansible niczym nie różnią się
od maszyn wirtualnych. `--privileged` jest potrzebne systemd w kontenerze i służy tylko do celów labu.

## Struktura

| Ścieżka | Rola |
|---|---|
| `ansible.cfg`, `env.sh` | konfiguracja Ansible i środowiska powłoki |
| `inventory/hosts`, `inventory/group_vars/` | lista hostów i zmienne (hasła w Ansible Vault) |
| `playbook.yml` | główny playbook: `playbooks/db.yml` → `playbooks/app.yml` |
| `playbooks/verify.yml` | test całości: usługa, `/health`, zapis i odczyt notatki |
| `roles/common`, `roles/postgres`, `roles/notes_app` | role: `tasks`, `handlers`, `templates`, `files`, `defaults` |
| `hosts-docker/` | obraz i skrypt tworzący hosty docelowe |

## Uruchomienie (w WSL)

```bash
# raz: Ansible w środowisku wirtualnym
sudo apt install python3-venv && python3 -m venv ~/ansible-venv && ~/ansible-venv/bin/pip install ansible ansible-lint

source env.sh
./hosts-docker/hosts.sh up        # hosty docelowe + klucz SSH + known_hosts
./init-vault.sh                   # losowe hasło bazy zaszyfrowane w vault.yml
ansible all -m ping
ansible-playbook playbook.yml
ansible-playbook playbooks/verify.yml
./hosts-docker/hosts.sh down      # sprzątanie
```

## Tagi

`common`, `db`, `packages`, `deploy`, `config`, `service`, `logging`, `monitoring`, `smoke`

```bash
ansible-playbook playbook.yml --tags config            # sama konfiguracja + restart, jeśli się zmieniła
ansible-playbook playbook.yml --tags deploy --limit web1
ansible-playbook playbook.yml --check --diff           # podgląd zmian bez wykonywania
```

## Logi i monitoring

- `/var/log/notes-app/app.log` – logi aplikacji, `/var/log/notes-app/monitor.log` – wyniki sprawdzeń
  (kopia: `journalctl -t notes-app-monitor`). Rotacja: codziennie lub po 10 MB, 7 archiwów.
- Timer `notes-app-monitor.timer` co 30 s sprawdza `/health`: brak odpowiedzi 2 razy z rzędu → restart usługi,
  kod 503 (baza niedostępna) → tylko alarm. Awarię procesu obsługuje `Restart=on-failure` w systemd.

## Sekrety

Hasło bazy jest w `vault.yml` (Ansible Vault), a hasło vaulta w `~/.lab08_vault_pass`. Oba pliki są poza repozytorium.
