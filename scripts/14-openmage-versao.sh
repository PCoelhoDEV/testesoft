#!/usr/bin/env bash
set -u
source "$(cd "$(dirname "$0")/.." && pwd)/lib/common.sh"
ask_auth
ask_url
start_log "14-openmage-versao"
python3 - "$ORIGIN" <<'PY'
import hashlib,sys,urllib.request,urllib.error
origin=sys.argv[1]
files=['js/varien/js.js','js/varien/form.js','js/mage/cookies.js','js/mage/translate.js','js/prototype/prototype.js','js/scriptaculous/effects.js','skin/frontend/base/default/css/styles.css']
tags=['v20.19.5','v20.19.4','v20.19.3','v20.19.2','v20.19.1','v20.19.0','v20.18.7','v20.18.6','v20.18.5','v20.18.4','v20.18.3','v20.18.2','v20.18.0','v20.17.0','v20.16.0','v20.15.0','v20.14.0','v20.13.0','v20.12.0','v20.11.0','v20.10.0','v20.9.0','v20.8.0','v20.7.0','v20.6.0','v20.5.0','v20.4.0','v20.3.0','v20.2.0','v20.1.0','v20.0.0']
def fetch(url):
    try:
        req=urllib.request.Request(url,headers={'User-Agent':'Mozilla/5.0 rce-framework-pedro'})
        with urllib.request.urlopen(req,timeout=20) as r: return r.read()
    except Exception: return b''
target={}
print('== Hashes do alvo ==')
for f in files:
    data=fetch(origin+'/'+f)
    h=hashlib.sha256(data).hexdigest() if data else '-'
    target[f]=h
    print(f,len(data),h[:16])
print('\n== Comparação com tags OpenMage no GitHub ==')
for tag in tags:
    matches=[]
    for f in files:
        data=fetch(f'https://raw.githubusercontent.com/OpenMage/magento-lts/{tag}/{f}')
        if data and hashlib.sha256(data).hexdigest()==target[f]: matches.append(f)
    print(tag,'matches',len(matches),','.join(matches))
print('\nLeitura: match em arquivo core é pista forte de faixa de versão. Zero match pode ser minificação, customização, CDN alterando arquivo ou versão fora da lista.')
PY
finish_log
