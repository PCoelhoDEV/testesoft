#!/usr/bin/env bash
source "$(dirname "$0")/../lib/common.sh"
ask_auth
ask_url
start_log "03-superficie-rce"

python3 - "$ALVO" "$ORIGIN" <<'PY'
import re, sys, urllib.parse, urllib.request, ssl
from collections import Counter
alvo, origin = sys.argv[1], sys.argv[2]
ctx=ssl._create_unverified_context()

def fetch(url):
    req=urllib.request.Request(url, headers={'User-Agent':'Mozilla/5.0'})
    try:
        with urllib.request.urlopen(req, timeout=20, context=ctx) as r:
            return r.status, r.read(5000000).decode('utf-8','ignore'), r.geturl()
    except urllib.error.HTTPError as e:
        return e.code, e.read(1000000).decode('utf-8','ignore'), e.geturl()
    except Exception as e:
        return 0, '', url

def clean(s):
    s=re.sub(r'(?i)(api[_-]?key|access[_-]?token|refresh[_-]?token|secret|password|passwd|dsn|service_role)(["\' ]*[:=]["\' ]*)[^"\' ,}]+', r'\1\2[redigido]', s)
    s=re.sub(r'AIza[0-9A-Za-z_-]{20,}', '[chave-google-redigida]', s)
    s=re.sub(r'eyJ[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+', '[jwt-redigido]', s)
    return re.sub(r'\s+',' ',s).strip()

status, html, final = fetch(alvo+'/')
print('status inicial:', status)
assets=[]
for m in re.finditer(r'(?:src|href)=["\']([^"\']+\.(?:js|css)(?:\?[^"\']*)?)["\']', html, re.I):
    u=urllib.parse.urljoin(final,m.group(1))
    if urllib.parse.urlparse(u).netloc == urllib.parse.urlparse(origin).netloc:
        assets.append(u)
assets=list(dict.fromkeys(assets))
texts=[html]
read=0
for u in assets[:60]:
    s,t,_=fetch(u)
    if t:
        texts.append(t); read+=1
    for chunk in re.findall(r'["\']([^"\']*chunk-[^"\']+\.js)["\']', t):
        cu=urllib.parse.urljoin(u,chunk)
        if urllib.parse.urlparse(cu).netloc == urllib.parse.urlparse(origin).netloc and cu not in assets:
            assets.append(cu)
print('arquivos JS/CSS lidos:', read)
blob='\n'.join(texts)

print('\n== Formulários e entradas ==')
for form in re.findall(r'<form\b[^>]*>.*?</form>', html, re.I|re.S)[:30]:
    action=re.search(r'action=["\']([^"\']*)',form,re.I)
    method=re.search(r'method=["\']([^"\']*)',form,re.I)
    inputs=re.findall(r'<(?:input|textarea|select)\b[^>]*(?:name|id|type)=["\']([^"\']+)',form,re.I)
    print('form', (method.group(1).upper() if method else 'GET'), clean(action.group(1) if action else ''), 'campos=', ','.join(inputs[:20]))
if 'type="file"' in html.lower() or "type='file'" in html.lower():
    print('SINAL: input de arquivo no HTML')

print('\n== Rotas e chamadas candidatas ==')
routes=set()
for pat in [r'path\s*:\s*["\']([^"\']+)["\']', r'["\'](/[a-zA-Z0-9._~!$&()*+,;=:@%/-]{2,120})["\']', r'["\']((?:api|auth|admin|upload|webhook|import|export|template|report|order|payment|checkout|user|account)[a-zA-Z0-9._~!$&()*+,;=:@%/-]*)["\']']:
    for r in re.findall(pat, blob):
        if not r.endswith(('.png','.jpg','.jpeg','.gif','.svg','.css','.woff','.woff2','.ttf')):
            routes.add(r)
for r in sorted(routes)[:250]: print(clean(r))

print('\n== Domínios citados ==')
domains=sorted(set(re.findall(r'https?://([a-zA-Z0-9.-]+\.[a-zA-Z]{2,})', blob)))
for d in domains[:200]: print(d)

print('\n== Palavras de risco ==')
words=['admin','upload','import','export','backup','restore','template','webhook','job','cron','queue','convert','pdf','image','ffmpeg','imagemagick','exif','xml','yaml','deserialize','eval','exec','spawn','child_process','multer','axios','lodash','jsonwebtoken','express-session','cookie','redirect','payment','checkout','coupon','price','pix','withdraw','balance','sourceMappingURL','service_role','apiKey','secret','staging','debug','graphql','swagger','openapi']
low=blob.lower()
for w in words:
    c=low.count(w.lower())
    if c: print(f'{w}: {c}')

print('\n== Trechos de sink e função perigosa, redigidos ==')
terms=['upload','import','backup','restore','template','webhook','convert','child_process','eval(','exec(','spawn(','deserialize','unserialize','pickle','yaml.load','xml','admin','apiUrl','baseUrl','staging','production']
seen=set()
for term in terms:
    for m in re.finditer(re.escape(term), blob, re.I):
        start=max(0,m.start()-180); end=min(len(blob),m.end()+220)
        snippet=clean(blob[start:end])
        key=(term,snippet[:120])
        if key in seen: continue
        seen.add(key)
        print(f'[{term}] {snippet[:420]}')
        break

print('\nLeitura: rota/palavra no bundle é mapa, não prova. Sink que importa é onde entrada encosta em código, comando, template, arquivo, XML, objeto serializado ou função admin.')
PY

echo
echo "Próxima etapa: ./scripts/04-cve-recente.sh"
finish_log
