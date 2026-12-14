#!/usr/bin/env bash
source "$(dirname "$0")/../lib/common.sh"
start_log "00-setup"

section "Ferramentas"
for cmd in curl jq python3 dig openssl whatweb nmap nuclei searchsploit msfconsole wpscan osv-scanner node; do
  if need "$cmd"; then echo "OK      $cmd"; else echo "FALTA   $cmd"; fi
done

section "Pacotes básicos"
read -r -p "Instalar/atualizar pacotes básicos com apt? Digite SIM: " resposta
if [ "$resposta" = "SIM" ]; then
  sudo apt update
  sudo apt install -y curl jq dnsutils openssl whatweb nmap python3 php-cli php-soap libxml2-utils unzip
else
  echo "Pulando apt."
fi

section "Nuclei"
if need nuclei; then
  nuclei -version || true
  nuclei -update-templates || true
  if [ -d "$HOME/nuclei-templates" ]; then
    echo "Templates CVE: $(find "$HOME/nuclei-templates" -iname '*CVE-*.yaml' | wc -l)"
    echo "Templates KEV/vKEV: $(grep -RilE 'kev|vkev' "$HOME/nuclei-templates" --include='*.yaml' 2>/dev/null | wc -l)"
    echo "Templates WordPress: $(grep -RilE 'wordpress|wp-plugin' "$HOME/nuclei-templates" --include='*.yaml' 2>/dev/null | wc -l)"
    echo "Templates RCE: $(grep -RilE 'rce|remote-code' "$HOME/nuclei-templates" --include='*.yaml' 2>/dev/null | wc -l)"
  fi
else
  echo "Nuclei não encontrado. Instale pelo método que você já usa e rode de novo."
fi

section "CISA KEV"
curl -fsSL "https://www.cisa.gov/sites/default/files/feeds/known_exploited_vulnerabilities.json" -o "$ROOT/dados/kev.json" && \
python3 - "$ROOT/dados/kev.json" <<'PY'
import json, sys
d=json.load(open(sys.argv[1]))
print("Versão:", d.get("catalogVersion"))
print("Total:", d.get("count") or len(d.get("vulnerabilities", [])))
PY

section "SearchSploit"
if need searchsploit; then
  searchsploit --version 2>/dev/null | head -n 3 || true
  read -r -p "Atualizar ExploitDB/SearchSploit agora? Digite SIM: " resposta
  if [ "$resposta" = "SIM" ]; then
    for repo in /opt/exploitdb /opt/exploitdb-papers; do
      if [ -d "$repo/.git" ]; then
        git config --global --add safe.directory "$repo" 2>/dev/null || true
      fi
    done
    searchsploit -u || echo "SearchSploit não atualizou. Veja dono/permissão do repositório."
  fi
else
  echo "SearchSploit não encontrado."
fi

section "Versões"
for cmd in nmap whatweb nuclei msfconsole node python3; do
  if need "$cmd"; then echo "-- $cmd"; "$cmd" --version 2>/dev/null | head -n 2 || "$cmd" -version 2>/dev/null | head -n 2 || true; fi
done

echo
echo "Se faltou WPScan ou OSV-Scanner, rode: ./scripts/00b-instalar-opcionais.sh"
echo "Setup pronto. Próxima etapa: ./scripts/01-identificar.sh"
