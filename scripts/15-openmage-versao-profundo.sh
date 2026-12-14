#!/usr/bin/env bash
set -u
source "$(cd "$(dirname "$0")/.." && pwd)/lib/common.sh"
ask_auth
ask_url
start_log "15-openmage-versao-profundo"
python3 - "$ORIGIN" <<'PY'
import hashlib,re,sys,urllib.request
origin=sys.argv[1]
files=['js/varien/js.js','js/varien/form.js','js/varien/product.js','js/varien/configurable.js','js/varien/accordion.js','js/mage/cookies.js','js/mage/translate.js','js/mage/captcha.js','js/prototype/prototype.js','js/prototype/validation.js','js/scriptaculous/effects.js','js/scriptaculous/controls.js','js/scriptaculous/dragdrop.js','js/scriptaculous/slider.js','skin/frontend/base/default/js/opcheckout.js','skin/frontend/base/default/js/bundle.js','skin/frontend/base/default/css/styles.css','skin/frontend/base/default/css/widgets.css','skin/frontend/base/default/css/print.css','lib/Varien/Js.php']
tags=['v20.19.5','v20.19.0','v20.18.2','v20.18.0','v20.17.0','v20.16.0','v20.15.0','v20.14.0','v20.13.0','v20.12.0','v20.11.0','v20.10.0','v20.9.0','v20.8.0','v20.7.0','v20.6.0','v20.5.0','v20.4.0','v20.3.0','v20.2.0','v20.1.0','v20.0.0','v19.5.3','v19.5.2','v19.5.1','v19.5.0','v19.4.23','v19.4.22','v19.4.21','v19.4.20','v19.4.19','v19.4.18','v19.4.17','v19.4.16','v19.4.15','v19.4.14','v19.4.13','v19.4.12','v19.4.11','v19.4.10']
def fetch(url):
    try:
        req=urllib.request.Request(url,headers={'User-Agent':'Mozilla/5.0 rce-framework-pedro'})
        with urllib.request.urlopen(req,timeout=20) as r: return r.read()
    except Exception: return b''
def norm(data):
    text=data.decode('utf-8','ignore')
    text=re.sub(r'/\*.*?\*/','',text,flags=re.S)
    text=re.sub(r'//[^\n]*','',text)
    return re.sub(r'\s+','',text).encode()
target={}; target_norm={}
print('== Arquivos do alvo ==')
for f in files:
    data=fetch(origin+'/'+f)
    target[f]=hashlib.sha256(data).hexdigest() if data else '-'
    target_norm[f]=hashlib.sha256(norm(data)).hexdigest() if data else '-'
    print(f,len(data),target[f][:12])
print('\n== Tags, match exato e normalizado ==')
for tag in tags:
    exact=[]; normalized=[]
    for f in files:
        data=fetch(f'https://raw.githubusercontent.com/OpenMage/magento-lts/{tag}/{f}')
        if not data: continue
        if hashlib.sha256(data).hexdigest()==target[f]: exact.append(f)
        if hashlib.sha256(norm(data)).hexdigest()==target_norm[f]: normalized.append(f)
    print(tag,'exato',len(exact),'normalizado',len(normalized),'arquivos_norm',','.join(normalized))
print('\nLeitura: vários matches normalizados na mesma faixa indicam versão provável. Um match só em arquivo que nunca muda não discrimina versão.')
PY
finish_log
