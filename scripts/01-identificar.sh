#!/usr/bin/env bash
source "$(dirname "$0")/../lib/common.sh"
ask_auth
ask_url
start_log "01-identificar"

section "Alvo"
echo "Host informado no terminal. A cópia redigida troca host/URL por [ALVO]."

section "DNS"
for tipo in A AAAA CNAME; do echo "-- $tipo"; dig +short "$HOST" "$tipo" || true; done
for tipo in MX NS SOA TXT; do echo "-- $tipo"; dig +noall +answer "$HOST" "$tipo" || true; done
echo "-- reverso IPv4"
dig +short "$HOST" A | grep -E '^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$' | while read -r ip; do echo "$ip -> $(dig +short -x "$ip" | head -n1)"; done

section "HTTP e HTTPS"
for esquema in http https; do
  echo "-- $esquema"
  curl -k -sS -o /dev/null -w 'status=%{http_code} tempo=%{time_total}s ip=%{remote_ip} redirect=%{redirect_url}\n' --max-time 12 "$esquema://$HOST/" || true
done

section "Cabeçalhos HTTPS sem cookie"
curl -k -sS -I --max-time 12 "$ORIGIN/" 2>&1 | redact_stream || true

section "Título"
curl -k -sS -L --max-time 15 "$ALVO/" 2>/dev/null | python3 -c 'import sys,re; h=sys.stdin.read(); m=re.search(r"<title[^>]*>(.*?)</title>",h,re.I|re.S); print(re.sub(r"\s+"," ",m.group(1)).strip() if m else "sem título")' || true

section "Certificado TLS"
if [ "${ALVO#https://}" != "$ALVO" ]; then
  echo | openssl s_client -connect "$HOST:443" -servername "$HOST" 2>/dev/null | openssl x509 -noout -issuer -subject -dates -ext subjectAltName 2>/dev/null || true
else
  echo "Alvo HTTP, sem TLS para ler."
fi

section "WhatWeb"
if need whatweb; then whatweb --color=never "$ALVO" 2>&1 | redact_stream || true; else echo "WhatWeb ausente."; fi

section "Nmap top 1000 com serviço e versão"
XML="$ROOT/saidas/identificacao-$(ts).xml"
echo "XML: $XML"
if need nmap; then
  sudo nmap -Pn -sV --version-light -T4 --max-retries 1 --reason --top-ports 1000 -oX "$XML" "$HOST" || true
else
  echo "Nmap ausente."
fi

section "Leitura rápida"
echo "Guarde: produto, versão, porta aberta, borda/CDN, login/admin/staging e qualquer serviço fora de 80/443."
echo "Próxima etapa: ./scripts/02-versao-config.sh"
finish_log
