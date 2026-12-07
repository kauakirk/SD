"""Gera docs/relatorio.html e, se o Edge existir, docs/relatorio.pdf."""

import pathlib
import re
import subprocess
import html

RAIZ = pathlib.Path(__file__).resolve().parents[1]
ORIGEM = RAIZ / "docs" / "relatorio.md"
HTML_SAIDA = RAIZ / "docs" / "relatorio.html"
PDF_SAIDA = RAIZ / "docs" / "relatorio.pdf"

EDGES = [
    pathlib.Path(r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe"),
    pathlib.Path(r"C:\Program Files\Microsoft\Edge\Application\msedge.exe"),
    pathlib.Path(r"C:\Program Files\Google\Chrome\Application\chrome.exe"),
]


def inline(texto):
    escapado = html.escape(texto)
    partes = escapado.split("**")
    saida = []
    for indice, parte in enumerate(partes):
        if indice % 2 == 1:
            saida.append("<strong>{0}</strong>".format(parte))
        else:
            saida.append(parte)
    return "".join(saida)


def converter(markdown):
    linhas = markdown.splitlines()
    blocos = []
    i = 0
    while i < len(linhas):
        linha = linhas[i]
        if linha.startswith("```"):
            i += 1
            codigo = []
            while i < len(linhas) and not linhas[i].startswith("```"):
                codigo.append(html.escape(linhas[i]))
                i += 1
            blocos.append("<pre>{0}</pre>".format("\n".join(codigo)))
            i += 1
            continue
        if linha.startswith("|"):
            tabela = []
            while i < len(linhas) and linhas[i].startswith("|"):
                tabela.append(linhas[i])
                i += 1
            blocos.append(tabela_html(tabela))
            continue
        if linha.startswith("### "):
            blocos.append("<h3>{0}</h3>".format(inline(linha[4:])))
        elif linha.startswith("## "):
            blocos.append("<h2>{0}</h2>".format(inline(linha[3:])))
        elif linha.startswith("# "):
            blocos.append("<h1>{0}</h1>".format(inline(linha[2:])))
        elif linha.startswith("- "):
            itens = []
            while i < len(linhas) and linhas[i].startswith("- "):
                itens.append("<li>{0}</li>".format(inline(linhas[i][2:])))
                i += 1
            blocos.append("<ul>{0}</ul>".format("".join(itens)))
            continue
        elif re.match(r"^\d+\. ", linha):
            itens = []
            while i < len(linhas) and re.match(r"^\d+\. ", linhas[i]):
                itens.append("<li>{0}</li>".format(inline(re.sub(r"^\d+\. ", "", linhas[i]))))
                i += 1
            blocos.append("<ol>{0}</ol>".format("".join(itens)))
            continue
        elif linha.strip() == "":
            pass
        else:
            blocos.append("<p>{0}</p>".format(inline(linha)))
        i += 1
    return "\n".join(blocos)


def tabela_html(linhas):
    def celulas(linha):
        return [parte.strip() for parte in linha.strip().strip("|").split("|")]

    cabecalho = celulas(linhas[0])
    corpo = [celulas(linha) for linha in linhas[2:]]
    th = "".join("<th>{0}</th>".format(inline(c)) for c in cabecalho)
    trs = []
    for linha in corpo:
        tds = "".join("<td>{0}</td>".format(inline(c)) for c in linha)
        trs.append("<tr>{0}</tr>".format(tds))
    return "<table><thead><tr>{0}</tr></thead><tbody>{1}</tbody></table>".format(th, "".join(trs))


def documento(corpo):
    return """<!DOCTYPE html>
<html lang="pt-BR">
<head>
<meta charset="utf-8">
<title>SOC distribuido</title>
<style>
  body {{ font-family: "Times New Roman", Times, serif; font-size: 12pt; line-height: 1.45; margin: 0; color: #111; }}
  main {{ max-width: 720px; margin: 0 auto; padding: 24px; }}
  h1 {{ font-size: 18pt; text-align: center; }}
  h2 {{ font-size: 14pt; margin-top: 1.4em; }}
  h3 {{ font-size: 12pt; margin-top: 1.1em; }}
  pre {{ font-family: Consolas, monospace; font-size: 9pt; white-space: pre-wrap; background: #f4f4f4; padding: 8px; }}
  table {{ border-collapse: collapse; width: 100%; margin: 0.8em 0; }}
  th, td {{ border: 1px solid #333; padding: 4px 6px; font-size: 10pt; vertical-align: top; }}
  @page {{ margin: 1.8cm; }}
</style>
</head>
<body><main>
{corpo}
</main></body>
</html>
""".format(corpo=corpo)


def main():
    html_doc = documento(converter(ORIGEM.read_text(encoding="utf-8")))
    HTML_SAIDA.write_text(html_doc, encoding="utf-8")
    print("HTML: {0}".format(HTML_SAIDA))
    navegador = next((caminho for caminho in EDGES if caminho.exists()), None)
    if navegador is None:
        print("Edge/Chrome nao encontrado. Abra o HTML e imprima em PDF.")
        return 0
    if PDF_SAIDA.exists():
        PDF_SAIDA.unlink()
    subprocess.run(
        [
            str(navegador),
            "--headless",
            "--disable-gpu",
            "--print-to-pdf={0}".format(PDF_SAIDA),
            HTML_SAIDA.as_uri(),
        ],
        check=False,
    )
    if PDF_SAIDA.exists():
        print("PDF: {0}".format(PDF_SAIDA))
        return 0
    print("O navegador nao gerou o PDF. Abra {0} e use Imprimir.".format(HTML_SAIDA))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
