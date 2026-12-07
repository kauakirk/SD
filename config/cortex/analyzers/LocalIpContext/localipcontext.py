#!/usr/bin/env python3
"""Analyzer do Cortex: contexto local de um endereco IP, sem API externa."""

import ipaddress

from cortexutils.analyzer import Analyzer


class LocalIpContext(Analyzer):
    def summary(self, raw):
        return {"taxonomies": [self.build_taxonomy(
            "info",
            "LocalIpContext",
            "escopo",
            raw.get("escopo", "desconhecido"),
        )]}

    def run(self):
        dado = self.get_data()
        try:
            endereco = ipaddress.ip_address(dado)
        except ValueError as erro:
            self.error("IP invalido: {0}".format(erro))
            return

        if endereco.is_loopback:
            escopo = "loopback"
        elif endereco.is_private:
            escopo = "privado"
        elif endereco.is_global:
            escopo = "publico"
        else:
            escopo = "especial"

        self.report({
            "ip": str(endereco),
            "versao": endereco.version,
            "escopo": escopo,
            "privado": endereco.is_private,
            "loopback": endereco.is_loopback,
            "global": endereco.is_global,
            "comentario": (
                "IP de laboratorio ou rede interna. Nao indica, sozinho, um atacante externo."
                if escopo in ("privado", "loopback")
                else "IP publico. Vale cruzar com uma fonte de reputacao se houver chave de API."
            ),
        })


if __name__ == "__main__":
    LocalIpContext().run()
