#!/usr/bin/env bash
source "$(dirname "$0")/../lib/common.sh"
start_log "00b-instalar-opcionais"
mkdir -p "$HOME/.local/bin"

section "OSV-Scanner"
if need osv-scanner; then
  echo "OSV-Scanner já existe: $(command -v osv-scanner)"
else
  ARCH="$(uname -m)"
  case "$ARCH" in
    x86_64|amd64) ASSET="osv-scanner_linux_amd64" ;;
    aarch64|arm64) ASSET="osv-scanner_linux_arm64" ;;
    *) echo "Arquitetura não mapeada: $ARCH"; ASSET="" ;;
  esac
  if [ -n "$ASSET" ]; then
    echo "Baixando binário oficial do OSV-Scanner: $ASSET"
    curl -fL "https://github.com/google/osv-scanner/releases/latest/download/$ASSET" -o "$HOME/.local/bin/osv-scanner"
    chmod +x "$HOME/.local/bin/osv-scanner"
  fi
fi
if [ -x "$HOME/.local/bin/osv-scanner" ]; then "$HOME/.local/bin/osv-scanner" --version || true; fi

section "WPScan"
if need wpscan; then
  echo "WPScan já existe: $(command -v wpscan)"
elif need docker; then
  echo "Docker encontrado. Baixando imagem oficial do WPScan."
  docker pull wpscanteam/wpscan
  cat > "$HOME/.local/bin/wpscan" <<'EOS'
#!/usr/bin/env bash
exec docker run --rm -it -e WPSCAN_API_TOKEN -v wpscan-db:/wpscan/.cache/wpscan/db wpscanteam/wpscan "$@"
EOS
  chmod +x "$HOME/.local/bin/wpscan"
  "$HOME/.local/bin/wpscan" --version --no-banner || true
else
  echo "Docker não encontrado. WPScan atual pede Ruby >= 3.3."
  echo "No Ubuntu 24.04, o caminho limpo é Docker. Sem Docker, instale Ruby novo e depois: gem install wpscan"
fi

section "PATH"
case ":$PATH:" in
  *":$HOME/.local/bin:"*) echo "~/.local/bin já está no PATH." ;;
  *)
    echo "Adicionando ~/.local/bin ao PATH no ~/.bashrc"
    grep -q '.local/bin' "$HOME/.bashrc" 2>/dev/null || echo 'export PATH="$HOME/.local/bin:$PATH"' >> "$HOME/.bashrc"
    export PATH="$HOME/.local/bin:$PATH"
    ;;
esac

section "Conferência"
for cmd in wpscan osv-scanner; do
  if need "$cmd"; then echo "OK      $cmd -> $(command -v "$cmd")"; else echo "FALTA   $cmd"; fi
done
echo "Se acabou de mexer no PATH, abra um terminal novo ou rode: source ~/.bashrc"
