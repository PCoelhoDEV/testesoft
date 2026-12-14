#!/usr/bin/env bash
set -u
source "$(cd "$(dirname "$0")/.." && pwd)/lib/common.sh"
ask_auth
ask_url
start_log "12-openmage-validacao"
python3 - "$ORIGIN" <<'PY'
import re,sys,urllib.request,urllib.error
origin=sys.argv[1]; ua={'User-Agent':'Mozilla/5.0 rce-framework-pedro'}
def req(path,data=None,headers=None):
    h=dict(ua); h.update(headers or {})
    r=urllib.request.Request(origin+path,data=data,headers=h,method='POST' if data is not None else 'GET')
    try:
        with urllib.request.urlopen(r,timeout=20) as x: return x.status,x.headers,x.read(500000).decode('utf-8','ignore')
    except urllib.error.HTTPError as e: return e.code,e.headers,e.read(500000).decode('utf-8','ignore')
    except Exception as e: return 0,{},type(e).__name__

print('\n== SOAP sem sessão, operação pública de país ==')
for op in ['directoryCountryList','catalogProductList']:
    body=f'''<?xml version="1.0" encoding="UTF-8"?><SOAP-ENV:Envelope xmlns:SOAP-ENV="http://schemas.xmlsoap.org/soap/envelope/" xmlns:ns1="urn:Magento"><SOAP-ENV:Body><ns1:{op}><sessionId>teste-sem-sessao</sessionId></ns1:{op}></SOAP-ENV:Body></SOAP-ENV:Envelope>'''.encode()
    st,h,text=req('/api/v2_soap/',body,{'Content-Type':'text/xml; charset=utf-8','SOAPAction':'urn:Magento/'+op})
    fault=re.findall(r'<fault(?:code|string)>(.*?)</fault(?:code|string)>',text,re.I|re.S)
    print(op,'status',st,'tamanho',len(text),'fault',[re.sub(r'\s+',' ',x)[:160] for x in fault])

print('\n== Depoimento/upload, só leitura do formulário e JS ==')
st,h,home=req('/')
forms=re.findall(r'<form\b[^>]*>.*?</form>',home,re.I|re.S)
for form in forms:
    if 'testimonial_img' in form:
        print('formulario depoimento encontrado tamanho',len(form))
        for attr in ['action','method','enctype']:
            m=re.search(attr+r'=["\']([^"\']+)',form,re.I); print(attr,re.sub(r'https?://[^/]+','[ALVO]',m.group(1)) if m else '-')
        print('campos',sorted(set(re.findall(r'name=["\']([^"\']+)',form,re.I))))
        print('accept',sorted(set(re.findall(r'accept=["\']([^"\']+)',form,re.I))))
        print('hidden',sorted(set(re.findall(r'type=["\']hidden["\'][^>]*name=["\']([^"\']+)',form,re.I))))
assets=sorted(set(re.findall(r'(?:src|href)=["\']([^"\']+\.js(?:\?[^"\']*)?)["\']',home,re.I)))
hits=[]
for a in assets[:80]:
    path=a if a.startswith('/') else '/'+a.split('/',3)[-1] if a.startswith('http') else '/'+a
    st,h,body=req(path.split('?')[0])
    if re.search(r'testimonial|depoimento',body,re.I):
        ext=sorted(set(re.findall(r'\b(?:jpg|jpeg|png|gif|webp|svg|php|phar|phtml)\b',body,re.I)))
        hits.append((path.split('?')[0],ext))
print('JS citando depoimento/testimonial:',hits[:20])

print('\n== Source maps CSS ==')
for p in ['/vendor/BIS2BIS/Search/view/web/frontend/css/search_base.css.map','/skin/frontend/megamix/2024/css/screen.css.map']:
    st,h,body=req(p); print(p,'status',st,'tamanho',len(body),'tipo',h.get('content-type',''))

print('\nLeitura: SOAP com fault de sessão/autenticação é barreira funcionando. SOAP devolvendo dado sem sessão é achado. Upload sem accept no HTML não prova aceite no servidor; validação real exige arquivo inofensivo e conta/fluxo combinado.')
PY
finish_log
