# Ściąga – Lab8: Ansible

Repo: https://github.com/K0L9/devops-lab08-ansible · Sprawozdanie: `Sprawozdania\DEVOPS_Lab8_Koval_Mykola_22887.pdf`

## Co zrobiliśmy (w 30 sekund)
- **Maszyna sterująca**: Ubuntu w WSL2, Ansible w `~/ansible-venv`. **Hosty**: kontenery z systemd i SSH: `web1`, `web2` (aplikacja), `db1` (PostgreSQL).
- `playbook.yml` → `playbooks/db.yml` (role `common`, `postgres`) → `playbooks/app.yml` (role `common`, `notes_app`).
- Aplikacja Flask w `/opt/notes-app`, konfiguracja w `/etc/notes-app`, usługa systemd `notes-app` (gunicorn, użytkownik `notes`).
- Dodatkowe: handler restartu, szablony Jinja2, logrotate, monitoring (timer systemd co 30 s), tagi, hasło w Ansible Vault.
- Wynik: pierwszy przebieg 4 min 23 s, kolejny `changed=0` (idempotencja).

## Dlaczego tak
- **WSL2**: Ansible jako maszyna sterująca nie działa natywnie na Windows.
- **Kontenery zamiast VM**: tworzą się w kilka sekund; systemd wymaga `--privileged` (tylko do labu).
- **Role**: porządek i ponowne użycie (przydadzą się w Lab9).
- **Własny użytkownik `notes`, kod należy do root**: aplikacja nie może zmienić własnego kodu.
- **503 ≠ brak odpowiedzi**: przy awarii bazy restart aplikacji nic nie da, więc monitor tylko zapisuje alarm.

## Najważniejsze komendy (w WSL, w katalogu projektu)
```bash
cd /mnt/c/Users/koval/devops-labs/lab08-ansible && source env.sh
./hosts-docker/hosts.sh up | status | down
ansible all -m ping
ansible-playbook playbook.yml                       # całość
ansible-playbook playbook.yml --tags config         # tylko sekcja
ansible-playbook playbook.yml --check --diff        # podgląd zmian
ansible-playbook playbooks/verify.yml               # test całości
ansible web -a "systemctl status notes-app"         # jedna komenda na grupie
ansible-vault view inventory/group_vars/all/vault.yml
```
Przeglądarka: http://localhost:8181 (web1), http://localhost:8182 (web2).
Po restarcie komputera: `./hosts-docker/hosts.sh up`. WSL gasi się bez otwartego okna, więc zostaw terminal Ubuntu otwarty.

## Pytania, które może zadać prowadzący
1. **Co to jest idempotencja i jak ją pokazać?**
   Wielokrotne uruchomienie daje ten sam stan. Moduły najpierw sprawdzają stan, a zmieniają tylko różnice. Dowód: drugi przebieg ma `changed=0`.
2. **Czym handler różni się od zwykłego zadania?**
   Uruchamia się tylko po `notify` od zadania, które coś zmieniło, raz, na końcu playa. U nas `flush_handlers` wykonuje go wcześniej, przed testem `/health`.
3. **Czy na hostach trzeba instalować agenta?**
   Nie. Ansible łączy się przez SSH (model push), wysyła moduł w Pythonie i go uruchamia. Potrzebne są SSH, Python i sudo.
4. **Jak chronione jest hasło do bazy?**
   `vault.yml` jest zaszyfrowany (AES256), hasło vaulta leży w `~/.lab08_vault_pass`, oba poza repo. Na hoście plik ma prawa 0640, a zadanie z hasłem ma `no_log`.
5. **Po co monitoring, skoro jest `Restart=on-failure`?**
   systemd reaguje na zakończenie procesu. Gdy proces żyje, ale nie odpowiada (demo: `SIGSTOP`), wykryje to dopiero odpytywanie `/health`.

## Napotkane problemy (krótko)
- `/mnt/c` ma prawa 777 → Ansible ignoruje `ansible.cfg` → `ANSIBLE_CONFIG` w `env.sh`.
- `No package matching 'curl'` → puste listy apt ze świeżą datą → stara data katalogu w obrazie.
- logrotate jako `notes` nie mógłby obciąć logu utworzonego przez root → rotacja jako root.
