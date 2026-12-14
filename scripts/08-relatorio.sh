#!/usr/bin/env bash
source "$(dirname "$0")/../lib/common.sh"

read -r -p "Nome curto do caso/lab: " CASO
CASO="${CASO:-caso}"
SAFE_CASO="$(echo "$CASO" | tr -cs 'A-Za-z0-9._-' '-')"
OUT="$ROOT/saidas/relatorio-${SAFE_CASO}-$(ts).md"

read -r -p "Produto identificado: " PRODUTO
read -r -p "Versão identificada ou faixa provável: " VERSAO
read -r -p "Perfil usado: " PERFIL
read -r -p "Exposição observada: " EXPOSICAO
read -r -p "Configuração relevante: " CONFIG
read -r -p "Achado confirmado, se houver: " CONFIRMADO
read -r -p "Achado provável/hipótese: " PROVAVEL
read -r -p "Não confirmado: " NAO_CONFIRMADO
read -r -p "Não testado: " NAO_TESTADO
read -r -p "Correção recomendada: " CORRECAO

{
  echo "# Relatório RCE - $CASO"
  echo
  echo "Data: $(date '+%Y-%m-%d %H:%M %Z')"
  echo
  echo "## Resumo"
  echo "- Produto: ${PRODUTO:-não informado}"
  echo "- Versão: ${VERSAO:-não confirmada}"
  echo "- Perfil: ${PERFIL:-não informado}"
  echo "- Exposição: ${EXPOSICAO:-não informada}"
  echo "- Configuração relevante: ${CONFIG:-não informada}"
  echo
  echo "## Confirmado"
  echo "${CONFIRMADO:-Nada confirmado ainda.}"
  echo
  echo "## Provável ou hipótese"
  echo "${PROVAVEL:-Sem hipótese registrada.}"
  echo
  echo "## Não confirmado"
  echo "${NAO_CONFIRMADO:-Sem item registrado.}"
  echo
  echo "## Não testado"
  echo "${NAO_TESTADO:-Sem item registrado.}"
  echo
  echo "## Correção recomendada"
  echo "${CORRECAO:-Atualizar produto/plugin/dependência, fechar exposição desnecessária, restringir admin/staging/dev, revisar upload/template/importação e procurar persistência se já houve exposição.}"
  echo
  echo "## Saídas recentes do framework"
  find "$ROOT/saidas" -maxdepth 1 -type f -printf '%T@ %p\n' | sort -nr | head -n 30 | cut -d' ' -f2- | while read -r f; do echo "- $f"; done
  echo
  echo "## Critério usado"
  echo "Produto + versão afetada + exposição + configuração perigosa + rota alcançável. CVE sem esse conjunto é hipótese, não confirmação."
} > "$OUT"

echo "Relatório: $OUT"
cat "$OUT"
