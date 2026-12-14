#!/usr/bin/env bash
set -u
source "$(cd "$(dirname "$0")/.." && pwd)/lib/common.sh"
ask_auth
ask_url
read -r -p "Marcador do teste anterior: " MARKER
start_log "17-openmage-upload-verificar"
export ORIGIN MARKER
python3 - <<'PY'
import os,re,urllib.request,urllib.error
origin=os.environ['ORIGIN']; marker=os.environ['MARKER']
paths=['/depoimentos/index/','/depoimentos/','/']
for path in paths:
    try:
        req=urllib.request.Request(origin+path,headers={'User-Agent':'Mozilla/5.0 rce-framework-pedro'})
        with urllib.request.urlopen(req,timeout=25) as r: status=r.status; text=r.read(1000000).decode('utf-8','ignore')
    except urllib.error.HTTPError as e: status=e.code; text=e.read(1000000).decode('utf-8','ignore')
    except Exception as e: print(path,'erro',type(e).__name__); continue
    imgs=re.findall(r'(?:src|href)=["\']([^"\']*(?:testimonial|depoimento|media)[^"\']*)["\']',text,re.I)
    print(path,'status',status,'tamanho',len(text),'marcador',marker in text,'arquivos_marcador',sum(marker in x for x in imgs))
    for img in imgs[:20]:
        if marker in img or 'testimonial' in img.lower(): print(' imagem_candidata',re.sub(r'https?://[^/]+','[origem]',img)[:220])
print('Leitura: marcador ou arquivo na listagem publica confirma gravacao/exposicao. Ausencia pode ser moderacao pendente, nao prova rejeicao.')
PY
finish_log
