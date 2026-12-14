# RCE Framework do Pedro

Framework de estudo e validação autorizada com foco em RCE. Ele não é um exploit automático. A ideia é descobrir produto, versão, exposição, configuração, superfície perigosa e CVE aplicável antes de qualquer prova.

## Regra central

```text
produto + versão afetada + exposto + configuração perigosa + rota alcançável
```

Sem esse conjunto, CVE é só hipótese.

## Ordem das etapas

```bash
./scripts/00-setup-atualizar.sh
./scripts/00b-instalar-opcionais.sh
./scripts/01-identificar.sh
./scripts/02-versao-config.sh
./scripts/03-superficie-rce.sh
./scripts/04-cve-recente.sh
./scripts/05-nuclei-perfil.sh
./scripts/06-validacao-benigna.sh
./scripts/07-codigo-dependencias.sh
./scripts/08-relatorio.sh
./scripts/09-lab-local.sh
```

Também existe menu:

```bash
./rce.sh
```

## O que cada etapa faz

- `00b`: instala opcionais que não vêm no apt do Ubuntu, OSV-Scanner por binário oficial e WPScan por Docker quando houver Docker.
- `00`: confere ferramentas, atualiza Nuclei, baixa CISA KEV, atualiza SearchSploit quando possível e mostra versões. Pergunta antes de usar sudo/apt.
- `01`: DNS, HTTP/HTTPS, cabeçalhos sem cookie, TLS, título, WhatWeb, Nmap top 1000 com serviço/versão e XML.
- `02`: fingerprint de produto, versão, plugin/tema, framework, arquivo estático, endpoint conhecido, CORS, cabeçalho de segurança e sinais de configuração.
- `03`: mapa de rota, API, formulário, upload, admin, template, importação, webhook, pagamento e palavras de risco no HTML/JS, com segredo redigido.
- `04`: CVE recente e aplicável por produto/versão/perfil usando KEV local, NVD, OSV e SearchSploit.
- `05`: Nuclei só pelo perfil identificado. Pergunta modo seguro ou completo, rate-limit e concorrência.
- `06`: validação benigna guiada para laboratório autorizado: marcador, aritmética de template, comparação de resposta e checklist de sink. Não planta arquivo, não cria persistência e não baixa dado de cliente.
- `07`: código e dependência: lockfile, OSV-Scanner quando existir, npm audit opcional e busca de sink perigoso no código.
- `08`: monta relatório separando confirmado, provável, não confirmado e não testado.
- `09`: sobe lab local de RCE só em 127.0.0.1:3000.

## Regras de uso

- Alvo sempre é perguntado no terminal com leitura escondida.
- Nenhum site, marca ou cabeçalho específico fica embutido nos scripts.
- Saída ganha cópia redigida sem host/URL.
- Token, cookie e chave não devem ser colados no chat.
- `LIKELY`, `UNKNOWN`, erro de script e CVE sem versão confirmada não são achado confirmado.
- RCE em produção só com autorização, escopo e prova mínima combinados. Para estudar payload, usa lab local.
