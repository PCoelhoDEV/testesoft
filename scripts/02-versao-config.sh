#!/usr/bin/env bash
source "$(dirname "$0")/../lib/common.sh"
ask_auth
ask_url
start_log "02-versao-config"

python3 - "$ALVO" "$ORIGIN" <<'PY'
import hashlib, re, sys, urllib.parse, urllib.request, ssl
alvo, origin = sys.argv[1], sys.argv[2]
ctx = ssl._create_unverified_context()

def fetch(url, method='GET', headers=None):
    req = urllib.request.Request(url, method=method, headers=headers or {'User-Agent':'Mozilla/5.0'})
    try:
        with urllib.request.urlopen(req, timeout=15, context=ctx) as r:
            body = r.read(3000000)
            return r.status, dict(r.headers), body, r.geturl()
    except urllib.error.HTTPError as e:
        return e.code, dict(e.headers), e.read(500000), e.geturl()
    except Exception as e:
        return 0, {}, str(e).encode(), url

def clean(s):
    s = re.sub(r'(?i)(api[_-]?key|token|secret|password|dsn|service_role)(["\' ]*[:=]["\' ]*)[^"\' ,}]+', r'\1\2[redigido]', s)
    s = re.sub(r'AIza[0-9A-Za-z_-]{20,}', '[chave-google-redigida]', s)
    s = re.sub(r'eyJ[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+', '[jwt-redigido]', s)
    return s

status, headers, body, final = fetch(alvo + '/')
html = body.decode('utf-8', 'ignore')
print('\n== Página inicial ==')
print('status:', status, 'tamanho:', len(body))
for k in ['server','x-powered-by','x-aspnet-version','x-generator','via','cf-ray','x-vercel-id','x-amz-cf-id']:
    if k in {x.lower() for x in headers}:
        print(k + ':', [v for x,v in headers.items() if k == x.lower()][0])
title = re.search(r'<title[^>]*>(.*?)</title>', html, re.I|re.S)
print('título:', re.sub(r'\s+',' ',title.group(1)).strip() if title else 'sem título')

print('\n== Sinais de produto e versão ==')
patterns = [
 ('generator', r'<meta[^>]+name=["\']generator["\'][^>]+content=["\']([^"\']+)'),
 ('magento', r'Magento|skin/frontend|js/varien|mage/cookies|catalogsearch|checkout/cart|customer/account'),
 ('openmage', r'OpenMage|skin/frontend|js/varien|prototype/prototype'),
 ('prestashop', r'PrestaShop|prestashop|/modules/|id_product'),
 ('opencart', r'OpenCart|route=common/home|catalog/view/theme'),
 ('woocommerce', r'WooCommerce|woocommerce|wp-content/plugins/woocommerce'),
 ('wordpress', r'wp-(?:content|includes|json|admin)'),
 ('wp plugin/tema', r'wp-content/(?:plugins|themes)/([a-zA-Z0-9._-]+)(?:/[^"\']*?[?&]ver=([0-9][0-9A-Za-z._-]*))?'),
 ('asset ver', r'(?:src|href)=["\'][^"\']+[?&]ver=([0-9][0-9A-Za-z._-]*)'),
 ('nextjs', r'/_next/|__NEXT_DATA__'),
 ('nuxt', r'/_nuxt/|__NUXT__'),
 ('angular', r'ng-version=["\']([^"\']+)|chunk-[A-Z0-9]+\.js|polyfills-[A-Z0-9]+\.js'),
 ('react', r'react|__REACT|data-reactroot'),
 ('vite', r'/@vite/client|/@fs/|vite/client'),
 ('laravel', r'laravel|csrf-token'),
 ('drupal', r'Drupal|sites/default/files|core/misc/drupal'),
 ('joomla', r'Joomla|/media/system/js|com_content'),
 ('aspnet', r'ASP\.NET|__VIEWSTATE|\.aspx'),
 ('tomcat', r'Tomcat|JSESSIONID'),
 ('express', r'Express'),
]
for name, pat in patterns:
    hits = re.findall(pat, html, re.I)
    if hits:
        vals=[]
        for h in hits[:20]:
            if isinstance(h, tuple): vals.append('/'.join(x for x in h if x) or 'sim')
            else: vals.append(h or 'sim')
        print(name + ':', ', '.join(sorted(set(vals))[:20]))

assets=[]
for m in re.finditer(r'(?:src|href)=["\']([^"\']+\.(?:js|css)(?:\?[^"\']*)?)["\']', html, re.I):
    u=urllib.parse.urljoin(final, m.group(1))
    if urllib.parse.urlparse(u).netloc == urllib.parse.urlparse(origin).netloc:
        assets.append(u)
assets=list(dict.fromkeys(assets))[:40]
print('\n== Assets do mesmo host ==')
for u in assets: print(urllib.parse.urlparse(u).path + ('?' + urllib.parse.urlparse(u).query if urllib.parse.urlparse(u).query else ''))

print('\n== Cabeçalhos de segurança e CORS ==')
lower={k.lower():v for k,v in headers.items()}
for k in ['strict-transport-security','content-security-policy','x-frame-options','x-content-type-options','referrer-policy','permissions-policy','access-control-allow-origin','access-control-allow-credentials']:
    print(k + ':', lower.get(k, 'ausente'))
s,h,b,_=fetch(origin+'/', method='OPTIONS', headers={'Origin':'https://origem-inventada.invalid','Access-Control-Request-Method':'GET','User-Agent':'Mozilla/5.0'})
hl={k.lower():v for k,v in h.items()}
print('OPTIONS origem inventada:', s, 'acao=', hl.get('access-control-allow-origin','ausente'), 'credenciais=', hl.get('access-control-allow-credentials','ausente'))

print('\n== Endpoints conhecidos, só status e tamanho ==')
paths=['/robots.txt','/sitemap.xml','/wp-json/','/xmlrpc.php','/wp-login.php','/readme.html','/license.txt','/swagger-ui.html','/swagger','/openapi.json','/api/docs','/graphql','/health','/healthz','/version','/.env','/.git/HEAD','/server-status','/actuator/health','/actuator/env','/debug','/admin','/login','/magento_version','/RELEASE_NOTES.txt','/app/etc/local.xml','/downloader/','/api/rest','/api/soap','/index.php/api/rest','/rest/V1/store/storeConfigs','/graphql','/media/custom_options/quote/','/var/log/system.log','/var/report/']
for p in paths:
    s,h,b,_=fetch(origin+p)
    ctype={k.lower():v for k,v in h.items()}.get('content-type','')
    print(f'{p:24} status={s:<3} tamanho={len(b):<8} tipo={ctype}')

print('\n== Favicon hash ==')
s,h,b,_=fetch(origin+'/favicon.ico')
print('status:', s, 'tamanho:', len(b), 'md5:', hashlib.md5(b).hexdigest() if b else 'sem corpo')
print('\nLeitura: versão em asset/readme/generator é pista forte. Endpoint 200 não prova falha; confirma produto, exposição ou configuração para cruzar com CVE.')
PY

echo
echo "Próxima etapa: ./scripts/03-superficie-rce.sh"
finish_log
