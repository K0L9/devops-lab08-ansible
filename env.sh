# Środowisko maszyny sterującej. Użycie w WSL:  source env.sh
# Projekt leży na dysku Windows (/mnt/c), gdzie każdy katalog ma prawa 777. Ansible ze względów
# bezpieczeństwa ignoruje wtedy ansible.cfg z bieżącego katalogu, więc wskazujemy go jawnie.
LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export ANSIBLE_CONFIG="$LAB_DIR/ansible.cfg"
export PATH="$HOME/ansible-venv/bin:$PATH"
export PYTHONWARNINGS=ignore     # ostrzeżenie biblioteki cryptography, bez wpływu na działanie
export LANG=C.UTF-8 LC_ALL=C.UTF-8
