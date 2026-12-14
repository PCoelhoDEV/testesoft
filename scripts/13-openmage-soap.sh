#!/usr/bin/env bash
set -u
source "$(cd "$(dirname "$0")/.." && pwd)/lib/common.sh"
ask_auth
ask_url
start_log "13-openmage-soap"
export ORIGIN
PHP_BIN=""
for candidato in php8.6 php8.5 php8.4 php8.3 php; do
  if command -v "$candidato" >/dev/null 2>&1 && "$candidato" -r 'exit(class_exists("SoapClient") ? 0 : 1);'; then PHP_BIN="$candidato"; break; fi
done
if [ -z "$PHP_BIN" ]; then echo "Nenhum PHP com SoapClient encontrado. Rode: ls /usr/bin/php* && php -v"; finish_log; exit 1; fi
echo "PHP usado: $PHP_BIN"
"$PHP_BIN" <<'PHP' 
<?php
$origin = getenv('ORIGIN');
foreach (['/api/v2_soap?wsdl=1','/api/soap?wsdl=1'] as $path) {
    echo "\n== $path ==\n";
    try {
        $client = new SoapClient($origin.$path, ['trace'=>false,'exceptions'=>true,'connection_timeout'=>15]);
        $funcs = $client->__getFunctions();
        echo "funcoes: ".count($funcs)."\n";
        foreach (array_slice($funcs,0,12) as $f) echo $f."\n";
        try {
            if (strpos($path,'v2') !== false) {
                $result = $client->directoryCountryList('sessao-falsa-teste');
            } else {
                $result = $client->call('sessao-falsa-teste','directory.country.list');
            }
            echo "resultado sem sessao valida: ".substr(json_encode($result),0,500)."\n";
        } catch (SoapFault $e) {
            echo "faultcode: ".$e->faultcode."\n";
            echo "faultstring: ".$e->faultstring."\n";
        }
    } catch (Throwable $e) {
        echo "erro cliente SOAP: ".$e->getMessage()."\n";
    }
}
echo "\nLeitura: fault de sessao/autenticacao e barreira funcionando. Dado devolvido com sessao falsa e achado.\n";
PHP
finish_log
