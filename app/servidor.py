"""API mínima da consulta de saldo.

Sobe vazia. Quem cria contas e sessões é o teste de aceite, pelo HTTP.
A porta vem do primeiro argumento; o padrão é 8765.

POST /encerrar existe para a suíte: o processo termina sozinho para a
cobertura de linhas ser gravada. Um kill no meio do caminho não grava.
"""

import sys
import threading

from flask import Flask, jsonify, request
from werkzeug.serving import make_server

app = Flask(__name__)
app.json.ensure_ascii = False

contas = {}
sessoes = {}


@app.get("/saude")
def saude():
    return jsonify({"status": "ok"})


@app.post("/contas")
def criar_conta():
    corpo = request.get_json()
    cliente = corpo["cliente"]
    contas[cliente] = {"cliente": cliente, "saldo": float(corpo["saldo"])}
    return jsonify(contas[cliente]), 201


@app.post("/sessao")
def abrir_sessao():
    corpo = request.get_json()
    cliente = corpo["cliente"]
    if cliente not in contas:
        return jsonify({"erro": "conta inexistente"}), 404
    token = f"tok-{cliente}"
    sessoes[token] = cliente
    return jsonify({"token": token, "cliente": cliente})


@app.get("/saldo")
def consultar_saldo():
    cliente = _cliente_autenticada()
    if cliente is None:
        return jsonify({"erro": "não autenticada"}), 401
    return jsonify(contas[cliente])


@app.post("/encerrar")
def encerrar():
    threading.Thread(target=app.config["SERVIDOR"].shutdown).start()
    return jsonify({"status": "encerrando"})


def _cliente_autenticada():
    cabecalho = request.headers.get("Authorization", "")
    prefixo = "Bearer "
    if not cabecalho.startswith(prefixo):
        return None
    return sessoes.get(cabecalho[len(prefixo) :])


def main():
    porta = int(sys.argv[1]) if len(sys.argv) > 1 else 8765
    httpd = make_server("127.0.0.1", porta, app)
    app.config["SERVIDOR"] = httpd
    httpd.serve_forever()


if __name__ == "__main__":
    main()
