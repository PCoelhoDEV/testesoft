#!/usr/bin/env bash
source "$(dirname "$0")/../lib/common.sh"
ask_auth
ask_url
start_log "05-nuclei-perfil"

echo "Perfis:"
list_profiles
read -r -p "Perfil identificado: " PERFIL
TAGS="$(profile_tags "$PERFIL" 2>/dev/null || true)"
if [ -z "$TAGS" ]; then echo "Perfil não encontrado."; finish_log; exit 1; fi

read -r -p "Modo seguro ou completo? [seguro]: " MODO
MODO="${MODO:-seguro}"
read -r -p "Rate-limit [10]: " RATE
RATE="${RATE:-10}"
read -r -p "Concorrência [5]: " CONC
CONC="${CONC:-5}"
read -r -p "Severidade [low,medium,high,critical]: " SEV
SEV="${SEV:-low,medium,high,critical}"

EXCLUDE_ARGS=()
if [ "$MODO" = "seguro" ]; then
  EXCLUDE_ARGS=(-exclude-tags dos,intrusive,fuzz)
  echo "Modo seguro: excluindo dos,intrusive,fuzz porque você escolheu seguro."
elif [ "$MODO" = "completo" ]; then
  echo "Modo completo: sem excluir dos,intrusive,fuzz."
else
  echo "Modo inválido. Use seguro ou completo."; finish_log; exit 1
fi

echo "Perfil: $PERFIL"
echo "Tags: $TAGS"
echo "Rate-limit: $RATE"
echo "Concorrência: $CONC"
echo "Severidade: $SEV"

section "Templates que entram no recorte"
nuclei -tags "$TAGS" -severity "$SEV" "${EXCLUDE_ARGS[@]}" -tl 2>/dev/null | tee "$ROOT/saidas/nuclei-lista-${PERFIL}-$(ts).txt" | head -n 250
COUNT="$(nuclei -tags "$TAGS" -severity "$SEV" "${EXCLUDE_ARGS[@]}" -tl 2>/dev/null | grep -E "\.yaml$" | wc -l)"
echo "Quantidade listada: $COUNT"
if [ "$COUNT" -eq 0 ]; then
  echo "Nenhum template com essa tag/severidade. Procurando template local pelo nome do perfil..."
  if [ -d "$HOME/nuclei-templates" ]; then
    grep -RilE "$PERFIL|magento|openmage" "$HOME/nuclei-templates" --include='*.yaml' 2>/dev/null | head -n 100 || true
  fi
  echo "Isso não é 0 matches. É ausência de template nesse recorte."
  echo "Use perfil php, misconfig ou geral-web, ou rode template específico por ID depois de confirmar produto/versão."
  finish_log
  exit 0
fi
read -r -p "Rodar Nuclei neste alvo autorizado? Digite SIM: " resposta
if [ "$resposta" != "SIM" ]; then echo "Parado antes do scan."; finish_log; exit 0; fi

OUT="$ROOT/saidas/nuclei-${PERFIL}-$(ts).txt"
nuclei -u "$ALVO" -tags "$TAGS" -severity "$SEV" "${EXCLUDE_ARGS[@]}" -rate-limit "$RATE" -c "$CONC" -o "$OUT" || true
echo "Saída Nuclei: $OUT"
echo "Se rodou template e deu 0 matches, fecha só esse recorte. Não prova aplicação segura."
finish_log
