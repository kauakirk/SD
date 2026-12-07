"""Testa a funcao que transforma um alerta do Wazuh no JSON do TheHive."""

import importlib.util
import json
import pathlib
import sys

RAIZ = pathlib.Path(__file__).resolve().parents[1]
MODULO = RAIZ / "config" / "wazuh" / "integrations" / "custom-thehive.py"
AMOSTRA = RAIZ / "testes" / "alerta-ssh.json"


def carregar():
    spec = importlib.util.spec_from_file_location("custom_thehive", MODULO)
    modulo = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(modulo)
    return modulo


def main():
    modulo = carregar()
    alerta = json.loads(AMOSTRA.read_text(encoding="utf-8"))
    corpo = modulo.montar(alerta)
    erros = []
    if corpo["type"] != "wazuh" or corpo["source"] != "Wazuh":
        erros.append("tipo ou fonte incorretos: {0}".format(corpo))
    if corpo["sourceRef"] != "wazuh-1700000000.100201":
        erros.append("sourceRef inesperado: {0}".format(corpo["sourceRef"]))
    if corpo["severity"] != 3:
        erros.append("severidade esperada 3, obtida {0}".format(corpo["severity"]))
    ips = [item["data"] for item in corpo["observables"] if item["dataType"] == "ip"]
    if ips != ["172.28.0.8", "172.28.0.3", "172.28.0.4"]:
        erros.append("IPs inesperados: {0}".format(ips))
    if modulo.severidade(6) != 1 or modulo.severidade(8) != 2 or modulo.severidade(15) != 4:
        erros.append("tabela de severidade falhou")
    if erros:
        print("FALHOU")
        print("\n".join(erros))
        return 1
    print("OK")
    print(json.dumps(corpo, ensure_ascii=False, indent=2))
    return 0


if __name__ == "__main__":
    sys.exit(main())
