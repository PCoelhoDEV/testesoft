const http = require("http");
const fs = require("fs");
const path = require("path");
const { exec } = require("child_process");

const uploads = path.join(__dirname, "uploads");
fs.mkdirSync(uploads, { recursive: true });

function json(res, status, data) {
  res.writeHead(status, { "Content-Type": "application/json" });
  res.end(JSON.stringify(data));
}

function body(req) {
  return new Promise((resolve) => {
    let data = "";
    req.on("data", (chunk) => (data += chunk));
    req.on("end", () => resolve(data));
  });
}

const server = http.createServer(async (req, res) => {
  const url = new URL(req.url, "http://127.0.0.1");

  if (req.method === "GET" && url.pathname === "/") {
    return json(res, 200, {
      lab: "RCE local",
      rotas: [
        "POST /vuln/calc {conta}",
        "POST /safe/calc {a,b}",
        "POST /vuln/convert {arquivo}",
        "POST /safe/convert {arquivo}",
        "POST /vuln/upload?nome=foto.js com corpo do arquivo",
        "GET /vuln/run?arquivo=foto.js",
        "POST /safe/upload?nome=foto.js com corpo do arquivo",
      ],
    });
  }

  if (req.method === "POST" && url.pathname === "/vuln/calc") {
    const dados = JSON.parse((await body(req)) || "{}");
    try {
      const resultado = eval(dados.conta);
      return json(res, 200, { resultado: String(resultado) });
    } catch (e) {
      return json(res, 400, { erro: e.message });
    }
  }

  if (req.method === "POST" && url.pathname === "/safe/calc") {
    const dados = JSON.parse((await body(req)) || "{}");
    const a = Number(dados.a);
    const b = Number(dados.b);
    if (!Number.isFinite(a) || !Number.isFinite(b)) return json(res, 400, { erro: "numero invalido" });
    return json(res, 200, { resultado: a + b });
  }

  if (req.method === "POST" && url.pathname === "/vuln/convert") {
    const dados = JSON.parse((await body(req)) || "{}");
    const comando = `echo convertendo ${dados.arquivo}`;
    return exec(comando, (erro, stdout, stderr) => {
      json(res, erro ? 400 : 200, { comando, saida: stdout.trim(), erro: stderr.trim() });
    });
  }

  if (req.method === "POST" && url.pathname === "/safe/convert") {
    const dados = JSON.parse((await body(req)) || "{}");
    const arquivo = String(dados.arquivo || "");
    if (!/^[a-zA-Z0-9._-]+\.(png|jpg|jpeg|webp)$/.test(arquivo)) {
      return json(res, 400, { erro: "nome de imagem invalido" });
    }
    return json(res, 200, { saida: `convertendo ${arquivo}` });
  }

  if (req.method === "POST" && url.pathname === "/vuln/upload") {
    const nome = path.basename(url.searchParams.get("nome") || "arquivo.txt");
    const conteudo = await body(req);
    fs.writeFileSync(path.join(uploads, nome), conteudo);
    return json(res, 200, { salvo: nome, aviso: "lab vulneravel aceita qualquer extensao" });
  }

  if (req.method === "GET" && url.pathname === "/vuln/run") {
    const nome = path.basename(url.searchParams.get("arquivo") || "");
    const arquivo = path.join(uploads, nome);
    if (!fs.existsSync(arquivo)) return json(res, 404, { erro: "arquivo nao encontrado" });
    try {
      delete require.cache[arquivo];
      const modulo = require(arquivo);
      return json(res, 200, { executou: nome, retorno: String(modulo) });
    } catch (e) {
      return json(res, 400, { erro: e.message });
    }
  }

  if (req.method === "POST" && url.pathname === "/safe/upload") {
    const nome = path.basename(url.searchParams.get("nome") || "");
    if (!/^[a-zA-Z0-9._-]+\.(png|jpg|jpeg|webp)$/.test(nome)) {
      return json(res, 400, { erro: "extensao nao permitida" });
    }
    const conteudo = await body(req);
    fs.writeFileSync(path.join(uploads, nome), conteudo);
    return json(res, 200, { salvo: nome });
  }

  return json(res, 404, { erro: "rota nao encontrada" });
});

server.listen(3000, "127.0.0.1", () => {
  console.log("Lab RCE em http://127.0.0.1:3000");
  console.log("So localhost. Ctrl+C para parar.");
});
