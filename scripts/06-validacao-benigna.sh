#!/usr/bin/env bash
source "$(dirname "$0")/../lib/common.sh"
ask_auth
ask_url
start_log "06-validacao-benigna"

cat <<'TXT'
Validação benigna para lab ou alvo autorizado.
Objetivo: provar comportamento sem plantar arquivo, sem persistência e sem baixar dado de cliente.

Escolha o tipo de sink suspeito:
1 template
2 calculadora/expressão
3 conversão/comando
4 upload
5 XML/YAML/desserialização
6 admin/importação/backup
7 só checklist
TXT
read -r -p "Tipo [7]: " TIPO
TIPO="${TIPO:-7}"

if [ "$TIPO" != "7" ]; then
  echo
  echo "Informe um caminho do lab/alvo autorizado usando {input} onde entra o dado testado."
  echo "Exemplo de formato: /rota?nome={input}"
  read -r -s -p "Caminho com {input} (não aparece): " CAMINHO
  echo
  read -r -p "Método GET ou POST [GET]: " METODO
  METODO="${METODO:-GET}"
fi

python3 - "$ORIGIN" "$TIPO" "${CAMINHO:-}" "${METODO:-GET}" <<'PY'
import sys, urllib.parse, urllib.request, ssl, hashlib
origin, tipo, caminho, metodo = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4].upper()
ctx=ssl._create_unverified_context()

def probe(valor):
    path=caminho.replace('{input}', urllib.parse.quote(valor, safe=''))
    url=origin+path
    data=None
    headers={'User-Agent':'Mozilla/5.0'}
    if metodo=='POST':
        data=urllib.parse.urlencode({'input':valor}).encode()
        headers['Content-Type']='application/x-www-form-urlencoded'
    req=urllib.request.Request(url, data=data, method=metodo, headers=headers)
    try:
        with urllib.request.urlopen(req, timeout=15, context=ctx) as r:
            body=r.read(500000)
            return r.status, len(body), hashlib.md5(body).hexdigest()[:12], body[:500].decode('utf-8','ignore')
    except urllib.error.HTTPError as e:
        body=e.read(500000)
        return e.code, len(body), hashlib.md5(body).hexdigest()[:12], body[:500].decode('utf-8','ignore')
    except Exception as e:
        return 0,0,'',str(e)

if tipo != '7' and caminho:
    testes={
      '1':['marcador-pedro-123','{{7*7}}','${7*7}','#{7*7}','<%= 7*7 %>'],
      '2':['2+2','7*7','marcador-pedro-123'],
      '3':['foto.png','foto-pedro-123.png'],
      '4':['foto.png','foto.txt'],
      '5':['marcador-pedro-123','<x>1</x>'],
      '6':['marcador-pedro-123'],
    }.get(tipo,['marcador-pedro-123'])
    print('\n== Comparação benigna ==')
    for valor in testes:
        status,size,digest,preview=probe(valor)
        print(f'entrada={valor!r} status={status} tamanho={size} hash={digest}')
        if '49' in preview and '7*7' in valor:
            print('SINAL: resposta contém 49 para expressão 7*7. Pode ser template/expressão executando. Confirmar no lab e no código.')
        if 'marcador-pedro-123' in preview:
            print('SINAL: marcador refletido. Isso prova reflexão, não RCE sozinho.')

print('''
== Checklist de sink ==
[ ] Entrada do usuário chega em eval, Function, expressão, regra ou fórmula?
[ ] Entrada entra em comando do sistema ou opção de ferramenta externa?
[ ] Upload salva com nome/extensão do usuário e fica em pasta executável?
[ ] Upload é convertido, lido por parser, antivírus, PDF, imagem, vídeo ou ZIP?
[ ] Usuário controla template ou só valor dentro do template?
[ ] API aceita XML, YAML, objeto serializado, backup ou importação?
[ ] Admin/importar/restaurar/plugin/job/webhook está alcançável por conta comum?
[ ] Path traversal consegue escrever ou incluir arquivo, não só ler?
[ ] SSRF alcança metadata, painel interno, fila, Docker ou serviço admin?
[ ] Produto/plugin/dependência está em versão afetada e rota está alcançável?
[ ] Prova mínima combinada: status, tamanho, marcador, aritmética, callback ou id/whoami em lab?
''')
PY

echo "Se o sinal for forte, pare e confirme no código/lab antes de qualquer payload maior."
finish_log
