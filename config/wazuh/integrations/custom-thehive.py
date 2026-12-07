#!/usr/bin/env python3
"""Converte um alerta JSON do Wazuh em um alerta da API do TheHive 5.

O integratord chama este arquivo assim:
  custom-thehive.py <arquivo do alerta> <api_key> <hook_url> [debug] [opcoes] [timeout]
A chave efetiva e lida de /var/ossec/integrations/thehive.key quando o
ossec.conf envia o marcador "arquivo".
"""

import json
import sys
import urllib.error
import urllib.request

CHAVE_PADRAO = "/var/ossec/integrations/thehive.key"


def severidade(nivel):
    """Mapeia o nivel do Wazuh (0-15) para a severidade do TheHive (1-4)."""
    nivel = int(nivel or 0)
    if nivel >= 13:
        return 4
    if nivel >= 10:
        return 3
    if nivel >= 7:
        return 2
    return 1


def texto(*valores):
    for valor in valores:
        if isinstance(valor, str) and valor.strip() and valor.strip() != "any":
            return valor.strip()
    return None


def coletar_ips(alerta):
    dados = alerta.get("data") or {}
    agente = alerta.get("agent") or {}
    candidatos = [
        dados.get("srcip"),
        dados.get("id.orig_h"),
        dados.get("id.resp_h"),
        agente.get("ip"),
    ]
    vistos = []
    for ip in candidatos:
        if isinstance(ip, str) and ip.strip() and ip.strip() not in vistos and ip.strip() != "any":
            vistos.append(ip.strip())
    return vistos


def montar(alerta):
    """Monta o corpo de POST /api/v1/alert a partir do JSON do Wazuh."""
    regra = alerta.get("rule") or {}
    agente = alerta.get("agent") or {}
    dados = alerta.get("data") or {}
    nivel = regra.get("level", 0)
    identificador = alerta.get("id") or regra.get("id") or "sem-id"
    origem = texto(dados.get("id.orig_h"), dados.get("srcip")) or "desconhecida"
    log_original = str(alerta.get("full_log") or "")[:1500]
    descricao = "\n".join(
        [
            "Regra: {0} (nivel {1})".format(regra.get("id"), nivel),
            "Descricao: {0}".format(regra.get("description", "")),
            "Agente: {0} ({1})".format(agente.get("name", "manager"), agente.get("id", "000")),
            "IP de origem observado: {0}".format(origem),
            "Log original:",
            log_original,
        ]
    )
    observaveis = [
        {
            "dataType": "ip",
            "data": ip,
            "message": "Extraido do alerta do Wazuh",
        }
        for ip in coletar_ips(alerta)
    ]
    usuario = texto(dados.get("srcuser"), dados.get("dstuser"), dados.get("client"))
    if usuario:
        observaveis.append(
            {
                "dataType": "other",
                "data": usuario,
                "message": "Usuario citado no evento",
            }
        )
    return {
        "type": "wazuh",
        "source": "Wazuh",
        "sourceRef": "wazuh-{0}".format(identificador),
        "title": "[Wazuh {0}] {1}".format(regra.get("id", "?"), regra.get("description", "Alerta"))[:500],
        "description": descricao,
        "severity": severidade(nivel),
        "tags": ["wazuh:rule={0}".format(regra.get("id")), "soc-lab"],
        "observables": observaveis,
    }


def ler_chave(argumento):
    if argumento and argumento not in ("arquivo", "-"):
        return argumento.strip()
    with open(CHAVE_PADRAO, encoding="utf-8") as arquivo:
        return arquivo.read().strip()


def enviar(url, chave, corpo, timeout):
    pedido = urllib.request.Request(
        url.rstrip("/") + "/api/v1/alert",
        data=json.dumps(corpo).encode("utf-8"),
        method="POST",
        headers={
            "Authorization": "Bearer {0}".format(chave),
            "Content-Type": "application/json",
        },
    )
    try:
        with urllib.request.urlopen(pedido, timeout=timeout) as resposta:
            return resposta.read().decode("utf-8", errors="replace")[:500]
    except urllib.error.HTTPError as erro:
        detalhe = erro.read().decode("utf-8", errors="replace")[:400]
        if erro.code == 400 and "exist" in detalhe.lower():
            return "alerta ja existia no TheHive"
        raise RuntimeError("TheHive HTTP {0}: {1}".format(erro.code, detalhe))


def main(argv):
    if len(argv) < 4:
        print("uso: custom-thehive.py <alerta> <api_key> <hook_url>", file=sys.stderr)
        return 1
    with open(argv[1], encoding="utf-8") as arquivo:
        alerta = json.load(arquivo)
    timeout = 20
    if len(argv) > 6 and str(argv[6]).isdigit():
        timeout = int(argv[6])
    try:
        chave = ler_chave(argv[2])
    except OSError as erro:
        print("nao foi possivel ler a chave do TheHive: {0}".format(erro), file=sys.stderr)
        return 1
    if not chave:
        print("chave do TheHive vazia", file=sys.stderr)
        return 1
    try:
        print(enviar(argv[3], chave, montar(alerta), timeout))
    except (urllib.error.URLError, OSError, RuntimeError) as erro:
        print(erro, file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
