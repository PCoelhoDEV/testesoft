#!/usr/bin/env bash
source "$(dirname "$0")/../lib/common.sh"
start_log "07-codigo-dependencias"

read -r -p "Pasta do projeto/lab: " PROJETO
if [ ! -d "$PROJETO" ]; then echo "Pasta não encontrada."; exit 1; fi
cd "$PROJETO" || exit 1
echo "Projeto: $PROJETO"

section "Manifestos e lockfiles"
find . -maxdepth 4 -type f \( -name 'package-lock.json' -o -name 'yarn.lock' -o -name 'pnpm-lock.yaml' -o -name 'requirements.txt' -o -name 'Pipfile.lock' -o -name 'poetry.lock' -o -name 'composer.lock' -o -name 'Gemfile.lock' -o -name 'go.mod' -o -name 'go.sum' -o -name 'pom.xml' -o -name 'build.gradle' -o -name 'Cargo.lock' \) -print

section "OSV-Scanner"
if need osv-scanner; then
  osv-scanner scan source -r . || true
else
  echo "OSV-Scanner ausente. Use script 04 para pacote específico ou instale depois."
fi

section "npm audit opcional"
if [ -f package-lock.json ] && need npm; then
  read -r -p "Rodar npm audit --omit=dev? Digite SIM: " resposta
  if [ "$resposta" = "SIM" ]; then npm audit --omit=dev || true; fi
fi

section "Sinks perigosos no código"
# Busca nomes de função e padrão perigoso. Não imprime segredo.
grep -RInE --exclude-dir=node_modules --exclude-dir=.git --exclude-dir=vendor \
  'eval\(|new Function|child_process|exec\(|execSync|spawn\(|shell[[:space:]]*[:=][[:space:]]*true|os\.system|subprocess|pickle\.loads|yaml\.load|unserialize|ObjectInputStream|BinaryFormatter|Marshal\.load|render_template_string|Template\(|compile\(|include\(|require\(.*req|fs\.writeFile.*req|multer|upload|adm-zip|unzip|extract|ffmpeg|convert|wkhtmltopdf|puppeteer|playwright' \
  . 2>/dev/null | redact_stream | head -n 300 || true

section "Rotas e funções de alto risco"
grep -RInE --exclude-dir=node_modules --exclude-dir=.git --exclude-dir=vendor \
  'admin|import|export|backup|restore|webhook|template|upload|convert|report|job|cron|queue|payment|checkout|coupon|withdraw|api-keys|service_role|DATABASE_URL' \
  . 2>/dev/null | redact_stream | head -n 300 || true

section "Arquivos de configuração presentes, sem conteúdo"
find . -maxdepth 4 -type f \( -name '.env*' -o -name 'docker-compose*.yml' -o -name 'Dockerfile*' -o -name '*.config.*' -o -name 'web.config' -o -name 'wp-config.php' \) -print

echo
echo "Leitura: sink no código só vira achado se entrada do usuário alcança ele sem trava suficiente."
