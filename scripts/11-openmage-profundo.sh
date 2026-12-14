#!/usr/bin/env bash
set -u
source "$(cd "$(dirname "$0")/.." && pwd)/lib/common.sh"
ask_auth
ask_url
start_log "11-openmage-profundo"
python3 - "$ORIGIN" <<'PY'
import re,sys,urllib.request,urllib.error
origin=sys.argv[1]; ua={'User-Agent':'Mozilla/5.0 rce-framework-pedro'}
def get(path):
    req=urllib.request.Request(origin+path,headers=ua)
    try:
        with urllib.request.urlopen(req,timeout=20) as r: return r.status,r.headers,r.read(900000).decode('utf-8','ignore')
    except urllib.error.HTTPError as e: return e.code,e.headers,e.read(900000).decode('utf-8','ignore')
    except Exception as e: return 0,{},''

print('\n== Admin e cookies, sem valores ==')
st,h,body=get('/admin')
print('admin status',st,'tamanho',len(body))
for name in ['strict-transport-security','content-security-policy','x-frame-options','x-content-type-options','referrer-policy']:
    print(name,':',h.get(name,'ausente'))
cookies=h.get_all('Set-Cookie') or []
for c in cookies:
    nome=c.split('=',1)[0]
    flags=[f for f in ['Secure','HttpOnly','SameSite'] if f.lower() in c.lower()]
    print('cookie',nome,'flags',','.join(flags) or 'nenhuma')
for word in ['captcha','recaptcha','turnstile','two-factor','2fa','form_key','forgotpassword']:
    print(word,body.lower().count(word.lower()))

print('\n== Operações SOAP/WSDL ==')
st,h,wsdl=get('/api/v2_soap?wsdl')
ops=sorted(set(re.findall(r'<(?:wsdl:)?operation name="([^"]+)"',wsdl)))
print('status',st,'tamanho',len(wsdl),'operacoes',len(ops))
for op in ops[:160]: print(op)

print('\n== Formulários da home, sem enviar ==')
st,h,home=get('/')
for form in re.findall(r'<form\b[^>]*>.*?</form>',home,re.I|re.S):
    tag=re.search(r'<form\b[^>]*>',form,re.I).group(0)
    action=re.search(r'action=["\']([^"\']*)',tag,re.I)
    method=re.search(r'method=["\']([^"\']*)',tag,re.I)
    enctype=re.search(r'enctype=["\']([^"\']*)',tag,re.I)
    fields=sorted(set(re.findall(r'name=["\']([^"\']+)',form,re.I)))
    files=len(re.findall(r'type=["\']file["\']',form,re.I))
    accepts=sorted(set(re.findall(r'accept=["\']([^"\']+)',form,re.I)))
    print('method',(method.group(1) if method else 'get'),'enctype',(enctype.group(1) if enctype else '-'),'file_inputs',files,'accept',accepts,'campos',','.join(fields[:20]),'action_path',(re.sub(r'https?://[^/]+','[ALVO]',action.group(1)) if action else '-'))

print('\n== Source maps em assets ==')
assets=sorted(set(re.findall(r'(?:src|href)=["\']([^"\']+\.(?:js|css)(?:\?[^"\']*)?)["\']',home,re.I)))
count=0
for a in assets[:60]:
    path=a if a.startswith('/') else '/'+a.split('/',3)[-1] if a.startswith('http') else '/'+a
    st,h,body=get(path.split('?')[0])
    maps=re.findall(r'sourceMappingURL=([^\s]+)',body)
    if maps:
        count+=len(maps); print(path.split('?')[0],'maps',maps[:3])
print('source maps encontrados',count)
print('\nLeitura: WSDL lista mapa de API legada. Cookie sem Secure/HttpOnly e admin sem captcha são configuração. Formulário com file input é superfície; não enviar arquivo nesta etapa.')
PY
finish_log
