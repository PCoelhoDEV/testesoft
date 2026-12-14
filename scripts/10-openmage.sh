#!/usr/bin/env bash
set -u
source "$(cd "$(dirname "$0")/.." && pwd)/lib/common.sh"
ask_auth
ask_url
start_log "10-openmage"

python3 - "$ORIGIN" <<'PY'
import re, sys, urllib.request, urllib.error
origin=sys.argv[1]
ua={'User-Agent':'Mozilla/5.0 rce-framework-pedro'}
def get(path):
    req=urllib.request.Request(origin+path,headers=ua)
    try:
        with urllib.request.urlopen(req,timeout=15) as r:
            body=r.read(600000)
            return r.status,r.headers.get('content-type',''),len(body),body.decode('utf-8','ignore')
    except urllib.error.HTTPError as e:
        body=e.read(600000)
        return e.code,e.headers.get('content-type',''),len(body),body.decode('utf-8','ignore')
    except Exception as e:
        return 0,type(e).__name__,0,''

paths=['/admin','/customer/account/login/','/checkout/cart/','/catalogsearch/result/?q=teste','/api/soap?wsdl','/api/v2_soap?wsdl','/index.php/api/soap?wsdl','/index.php/api/v2_soap?wsdl','/api/rest/products','/api/rest/customers','/rss/catalog/notifystock/','/rss/order/status/','/media/','/media/custom_options/','/media/custom_options/quote/','/skin/frontend/','/js/varien/js.js','/errors/','/errors/processor.php','/cron.php','/install.php','/get.php','/mage.php','/shell/','/var/log/','/var/report/','/app/etc/','/downloader/','/pkginfo/']
print('\n== Endpoints Magento/OpenMage, só leitura ==')
for p in paths:
    st,ct,size,body=get(p)
    title=''
    m=re.search(r'<title[^>]*>(.*?)</title>',body,re.I|re.S)
    if m: title=re.sub(r'\s+',' ',m.group(1)).strip()[:90]
    signals=[]
    for word in ['captcha','form_key','login[username]','login[password]','wsdl','definitions','faultcode','custom_options','file','upload','Index of','Magento','OpenMage']:
        if word.lower() in body.lower(): signals.append(word)
    print(f'{p:38} status={st} tamanho={size} tipo={ct[:35]} titulo={title!r} sinais={",".join(signals)}')

st,ct,size,home=get('/')
print('\n== Produto e upload na vitrine ==')
links=sorted(set(re.findall(r'href=["\']([^"\']+\.html(?:\?[^"\']*)?)["\']',home,re.I)))
product_links=[x for x in links if '/customer/' not in x and '/checkout/' not in x][:8]
print('links .html candidatos:',len(product_links))
for link in product_links[:3]:
    path=link if link.startswith('/') else '/'+link.split('/',3)[-1] if link.startswith('http') else '/'+link
    st,ct,size,body=get(path)
    forms=re.findall(r'<form[^>]*>',body,re.I)
    file_inputs=len(re.findall(r'type=["\']file["\']',body,re.I))
    words=[w for w in ['custom_options','options_','product_addtocart_form','enctype','multipart','upload','anexo','arquivo'] if w.lower() in body.lower()]
    print(f'produto status={st} tamanho={size} forms={len(forms)} file_inputs={file_inputs} sinais={",".join(words)}')

print('\n== Leitura ==')
print('Admin 200 confirma exposição de login, não acesso. SOAP/WSDL confirma API legada exposta. File input em produto confirma superfície de upload para validar versão e extensão com arquivo inofensivo.')
print('403 em app/etc, downloader, var/log e var/report é bom sinal. 404 grande repetido costuma ser página de erro da loja.')
PY

finish_log
