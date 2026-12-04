#!/usr/bin/env python3
import importlib.util
import os
import shutil
import sys

try:
    from playwright.sync_api import sync_playwright
except ImportError:
    print("pulado: playwright nao esta instalado neste interpretador.")
    sys.exit(3)

AQUI = os.path.dirname(os.path.abspath(__file__))
_spec = importlib.util.spec_from_file_location("app_completo", os.path.join(AQUI, "app-completo.py"))
casa = importlib.util.module_from_spec(_spec)
_argv, sys.argv = sys.argv, [os.path.join(AQUI, "app-completo.py")]
_spec.loader.exec_module(casa)
sys.argv = _argv

PRONTA = ("() => typeof ESQUEMA !== 'undefined' && ESQUEMA"
          " && !document.getElementById('conteudo').hasAttribute('aria-busy')")
CONTAR = """() => {
  window.__entradas = 0;
  document.getElementById('conteudo').addEventListener('animationstart', (e) => {
    if (e.target.id === 'conteudo' && e.animationName === 'pagina-entra') window.__entradas += 1;
  });
}"""


def ir(pag, rota):
    pag.evaluate("(r) => { location.hash = '#' + r; }", rota)
    pag.wait_for_function("(r) => ROTA.porta === r.split('/')[0]", arg=rota, timeout=60000)
    pag.wait_for_function(PRONTA, timeout=60000)
    pag.wait_for_timeout(500)


def main():
    ambiente = casa.montar_casa()
    proc, url = casa.sobe_servidor(ambiente)
    if not url:
        print("ERRO: o painel não subiu")
        return 2
    falhas = []
    try:
        with sync_playwright() as p:
            nav = p.chromium.launch()
            pag = nav.new_page(viewport={"width": 1829, "height": 1029})
            pag.goto(url)
            pag.wait_for_function(PRONTA, timeout=60000)
            pag.evaluate(CONTAR)
            ir(pag, "cuidar")
            if pag.evaluate("() => window.__entradas") != 1:
                falhas.append("a troca de porta não fez a página entrar: %r" % pag.evaluate("() => window.__entradas"))
            duracao = pag.evaluate("() => getComputedStyle(document.getElementById('conteudo')).animationDuration")
            if duracao != "0.34s":
                falhas.append("a entrada da página devia durar 340 ms, dura %s" % duracao)
            pag.evaluate("() => { render(); render(); }")
            pag.wait_for_timeout(300)
            if pag.evaluate("() => window.__entradas") != 1:
                falhas.append("repintar a mesma página repetiu a entrada: %r" % pag.evaluate("() => window.__entradas"))
            ir(pag, "ajustes")
            if pag.evaluate("() => window.__entradas") != 2:
                falhas.append("a segunda troca de porta não fez a página entrar")
            pag.evaluate("() => torrada('movimento')")
            nome = pag.evaluate("() => getComputedStyle(document.querySelector('.torrada')).animationName")
            if nome != "torrada-sobe":
                falhas.append("o aviso não sobe: animação %r" % nome)
            pag.emulate_media(reduced_motion="reduce")
            calma = pag.evaluate("() => getComputedStyle(document.getElementById('conteudo')).animationDuration")
            if calma != "0.001s":
                falhas.append("com movimento reduzido a entrada devia durar 1 ms, dura %s" % calma)
            nav.close()
    finally:
        proc.terminate()
        if os.path.isdir(casa.CASA):
            casa.encerrar_a_casa()
        shutil.rmtree(casa.BRINQUEDO, ignore_errors=True)
    for f in falhas:
        print("FALHOU: " + f)
    if falhas:
        return 1
    print("ok: a página entra a cada troca de porta, não repete a entrada ao repintar, o aviso sobe"
          " e o movimento reduzido cala tudo")
    return 0


if __name__ == "__main__":
    sys.exit(main())
