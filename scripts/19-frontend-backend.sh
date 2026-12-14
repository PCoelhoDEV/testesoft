#!/usr/bin/env bash
set -u
source "$(cd "$(dirname "$0")/.." && pwd)/lib/common.sh"
ask_auth
ask_url
start_log "19-frontend-backend"
export ORIGIN
python3 - <<'PY'
import os,re,urllib.request,urllib.error
origin=os.environ['ORIGIN']
def get(url):
    try:
        req=urllib.request.Request(url,headers={'User-Agent':'Mozilla/5.0 rce-framework-pedro'})
        with urllib.request.urlopen(req,timeout=25) as r: return r.status,dict(r.headers),r.read(1500000).decode('utf-8','ignore')
    except urllib.error.HTTPError as e: return e.code,dict(e.headers),e.read(1500000).decode('utf-8','ignore')
    except Exception as e: return 0,{},type(e).__name__
st,h,text=get(origin+'/')
print('home',st,'server',h.get('server'),'tamanho',len(text))
for k in ['content-security-policy','strict-transport-security','x-frame-options','x-content-type-options','referrer-policy','permissions-policy']:
    print(k,'presente' if k in {x.lower() for x in h} else 'ausente')
assets=sorted(set(re.findall(r'(?:src|href)=["\']([^"\']+\.(?:js|css)(?:\?[^"\']*)?)["\']',text)))
print('assets',len(assets))
alltext=text
for a in assets[:30]:
    url=a if a.startswith('http') else origin+'/'+a.lstrip('/')
    if not url.startswith(origin): continue
    s,hh,t=get(url); alltext+='\n'+t; print(' asset',s,len(t),a[:140])
for word in ['api','upload','admin','login','checkout','payment','pix','webhook','supabase','firebase','netlify','function','token','secret','service_role','sourceMappingURL']:
    print(word,len(re.findall(word,alltext,re.I)))
domains=sorted(set(re.findall(r'https?://([a-z0-9.-]+\.[a-z]{2,})',alltext,re.I)))
print('dominios_citados',','.join(domains[:40]))
for path in ['/robots.txt','/sitemap.xml','/.env','/.git/HEAD','/.netlify/functions/','/api/','/admin','/login']:
    s,hh,t=get(origin+path); print(path,s,len(t),hh.get('content-type','')[:60])
print('Leitura: front estatico nao executa upload PHP. Backend/API citado e a superficie real para logica, auth e RCE.')
PY
finish_log
