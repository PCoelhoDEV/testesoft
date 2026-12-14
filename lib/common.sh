#!/usr/bin/env bash
set -u

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
mkdir -p "$ROOT/dados" "$ROOT/saidas"

ts() { date +%Y%m%d-%H%M%S; }

need() { command -v "$1" >/dev/null 2>&1; }

ask_auth() {
  local resposta
  read -r -p "Você tem autorização para testar este alvo/lab? Digite SIM: " resposta
  if [ "$resposta" != "SIM" ]; then
    echo "Parado. Sem autorização confirmada, não roda."
    exit 1
  fi
}

ask_url() {
  read -r -s -p "URL ou domínio autorizado (não aparece): " ALVO_RAW
  echo
  if [ -z "${ALVO_RAW:-}" ]; then echo "URL vazia."; exit 1; fi
  case "$ALVO_RAW" in
    http://*|https://*) ALVO="$ALVO_RAW" ;;
    *) ALVO="https://$ALVO_RAW" ;;
  esac
  ALVO="${ALVO%/}"
  HOST="$(python3 -c 'import sys,urllib.parse; print(urllib.parse.urlparse(sys.argv[1]).hostname or "")' "$ALVO")"
  ORIGIN="$(python3 -c 'import sys,urllib.parse; u=urllib.parse.urlparse(sys.argv[1]); print(f"{u.scheme}://{u.netloc}")' "$ALVO")"
  export ALVO HOST ORIGIN
}

start_log() {
  local nome="$1"
  LOG="$ROOT/saidas/${nome}-$(ts).txt"
  exec > >(tee "$LOG") 2>&1
  echo "Saída: $LOG"
}

finish_log() {
  if [ -n "${LOG:-}" ] && [ -n "${HOST:-}" ]; then
    local redigido="${LOG}.redigido.txt"
    python3 - "$LOG" "$redigido" "$HOST" "${ALVO:-}" "${ORIGIN:-}" <<'PY'
import sys
log, out, host, alvo, origin = sys.argv[1:6]
text = open(log, encoding='utf-8', errors='ignore').read()
for value in sorted({host, alvo, origin}, key=len, reverse=True):
    if value:
        text = text.replace(value, '[ALVO]')
open(out, 'w', encoding='utf-8').write(text)
print(f"Cópia redigida: {out}")
PY
  fi
}

section() {
  echo
  echo "== $1 =="
}

redact_stream() {
  sed -E \
    -e 's/(set-cookie:)[^[:cntrl:]]*/\1 [redigido]/I' \
    -e 's/(authorization:)[^[:cntrl:]]*/\1 [redigido]/I' \
    -e 's/(x-forwarded-for:)[^[:cntrl:]]*/\1 [redigido]/I' \
    -e 's/(report-to:)[^[:cntrl:]]*/\1 [redigido]/I' \
    -e 's/(nel:)[^[:cntrl:]]*/\1 [redigido]/I' \
    -e 's/((api[_-]?key|access[_-]?token|refresh[_-]?token|secret|password|passwd|dsn|service_role)["'"'"' ]*[:=]["'"'"' ]*)[^"'"'"' ,}]+/\1[redigido]/Ig' \
    -e 's/AIza[0-9A-Za-z_-]{20,}/[chave-google-redigida]/g' \
    -e 's/eyJ[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+/[jwt-redigido]/g'
}

profile_tags() {
  local perfil="$1"
  awk -F '\t' -v p="$perfil" 'NR>1 && $1==p {print $3; found=1} END {exit !found}' "$ROOT/perfis/perfis.tsv"
}

list_profiles() {
  awk -F '\t' 'NR>1 {printf "%-16s %s\n", $1, $2}' "$ROOT/perfis/perfis.tsv"
}
