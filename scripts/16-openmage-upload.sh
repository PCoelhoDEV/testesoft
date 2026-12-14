#!/usr/bin/env bash
set -u
source "$(cd "$(dirname "$0")/.." && pwd)/lib/common.sh"
ask_auth
ask_url
start_log "16-openmage-upload"
echo "Aviso: este teste envia depoimento de teste. Pode criar registro pendente na loja."
echo "O PNG valido de comparacao mostra como e a resposta de aceite. Sem ele, aceite e recusa podem parecer iguais."
read -r -p "Incluir PNG valido de comparacao? Digite SIM ou NAO: " com_png
read -r -p "Confirmar envio de depoimento de teste? Digite SIM: " confirma
[ "$confirma" = "SIM" ] || { echo "Parado."; finish_log; exit 0; }
export ORIGIN COM_PNG="$com_png"
python3 - <<'PY'
import base64, http.cookiejar, os, re, time, urllib.error, urllib.parse, urllib.request, uuid

origin = os.environ['ORIGIN']
com_png = os.environ.get('COM_PNG', '').strip().upper() == 'SIM'
marker = 'teste-seguranca-' + uuid.uuid4().hex[:8]
UA = {'User-Agent': 'Mozilla/5.0 rce-framework-pedro'}

class NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        return None

jar = http.cookiejar.CookieJar()
opener = urllib.request.build_opener(urllib.request.HTTPCookieProcessor(jar), NoRedirect)

def fetch(req):
    try:
        with opener.open(req, timeout=25) as r:
            return r.status, r.headers, r.read(500000).decode('utf-8', 'ignore')
    except urllib.error.HTTPError as e:
        return e.code, e.headers, e.read(500000).decode('utf-8', 'ignore')
    except Exception as e:
        return 0, {}, type(e).__name__ + ': ' + str(e)

st, _, home = fetch(urllib.request.Request(origin + '/', headers=UA))
m = re.search(r'name=["\']form_key["\'][^>]*value=["\']([^"\']+)', home) or \
    re.search(r'value=["\']([^"\']+)["\'][^>]*name=["\']form_key', home)
form_key = m.group(1) if m else ''
print('Home status', st, '| cookies', [c.name for c in jar], '| form_key', 'presente' if form_key else 'ausente')

def submit(filename, content, ctype):
    boundary = '----rce' + uuid.uuid4().hex
    fields = {'usuario': 'Teste Seguranca', 'cidade': 'Sao Paulo', 'estado': 'SP',
              'email': 'teste-seguranca@example.com', 'rating_summary': '5',
              'texto': marker, 'testimonialForm': '1'}
    if form_key:
        fields['form_key'] = form_key
    body = b''
    for k, v in fields.items():
        body += f'--{boundary}\r\nContent-Disposition: form-data; name="{k}"\r\n\r\n{v}\r\n'.encode()
    body += (f'--{boundary}\r\nContent-Disposition: form-data; name="testimonial_img"; '
             f'filename="{filename}"\r\nContent-Type: {ctype}\r\n\r\n').encode() \
        + content + f'\r\n--{boundary}--\r\n'.encode()
    req = urllib.request.Request(origin + '/depoimentos/index/submit/', data=body,
        headers={**UA, 'Content-Type': 'multipart/form-data; boundary=' + boundary,
                 'Referer': origin + '/'}, method='POST')
    st, headers, text = fetch(req)
    loc = headers.get('Location', '') if hasattr(headers, 'get') else ''
    loc_path = urllib.parse.urlparse(loc).path if loc else ''
    clean = re.sub(r'\s+', ' ', re.sub(r'<[^>]+>', ' ', text)).lower()
    sinais = [w for w in ['obrigado', 'sucesso', 'recebido', 'erro', 'invalid', 'inválid',
                          'permitid', 'extens', 'formato', 'somente imagem', 'tipo de arquivo']
              if w in clean]
    return {'arquivo': filename, 'status': st, 'redirect': loc_path or '-',
            'tamanho': len(text), 'sinais': sinais,
            'marcador_na_resposta': marker in text or filename in text}

png_1x1 = base64.b64decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8Xw8AAwMCAO+ip1sAAAAASUVORK5CYII=')
testes = []
if com_png:
    testes.append((marker + '.png', png_1x1, 'image/png'))
testes += [
    (marker + '.txt', b'teste de upload inofensivo\n', 'text/plain'),
    (marker + '.php', b'teste de upload inofensivo, sem codigo\n', 'text/plain'),
    (marker + '.svg', b'<svg xmlns="http://www.w3.org/2000/svg"><text>teste</text></svg>', 'image/svg+xml'),
]

resultados = []
for i, (filename, content, ctype) in enumerate(testes):
    if i:
        time.sleep(2)
    r = submit(filename, content, ctype)
    resultados.append(r)
    print(r['arquivo'], '| status', r['status'], '| redirect', r['redirect'],
          '| tamanho', r['tamanho'], '| sinais', r['sinais'],
          '| marcador_na_resposta', r['marcador_na_resposta'])

print('Marcador:', marker)
base = next((r for r in resultados if r['arquivo'].endswith('.png')), None)
if base:
    assinatura = (base['status'], base['redirect'])
    for r in resultados:
        if r is base:
            continue
        igual = (r['status'], r['redirect']) == assinatura
        print('Comparacao', r['arquivo'], ':', 'mesma assinatura do PNG aceito' if igual
              else 'assinatura diferente do PNG')
print('Leitura: extensao com a mesma assinatura do PNG provavelmente passou na validacao do formulario.')
print('Assinatura diferente, com sinal de erro ou formato, indica barreira. Isso nao prova onde gravou nem se executa.')
print('Nao acessar nem executar arquivo enviado. O marcador serve para o dono achar e apagar os registros de teste.')
PY
finish_log
