#!/usr/bin/env bash
ROOT="$(cd "$(dirname "$0")" && pwd)"
while true; do
  cat <<'TXT'

RCE Framework do Pedro
0 setup e atualização
0b instalar WPScan e OSV-Scanner
1 identificar alvo/lab
2 versão e configuração
3 superfície RCE
4 CVE recente por produto/versão/perfil
5 Nuclei por perfil
6 validação benigna
7 código e dependências
8 relatório
9 lab local
q sair
TXT
  read -r -p "Escolha: " opcao
  case "$opcao" in
    0) "$ROOT/scripts/00-setup-atualizar.sh" ;;
    0b) "$ROOT/scripts/00b-instalar-opcionais.sh" ;;
    1) "$ROOT/scripts/01-identificar.sh" ;;
    2) "$ROOT/scripts/02-versao-config.sh" ;;
    3) "$ROOT/scripts/03-superficie-rce.sh" ;;
    4) "$ROOT/scripts/04-cve-recente.sh" ;;
    5) "$ROOT/scripts/05-nuclei-perfil.sh" ;;
    6) "$ROOT/scripts/06-validacao-benigna.sh" ;;
    7) "$ROOT/scripts/07-codigo-dependencias.sh" ;;
    8) "$ROOT/scripts/08-relatorio.sh" ;;
    9) "$ROOT/scripts/09-lab-local.sh" ;;
    q|Q) exit 0 ;;
    *) echo "Opção inválida." ;;
  esac
done
