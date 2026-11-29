#!/usr/bin/env python3
"""Le sfo.xml e gera param.sfo via PkgTool.Core, ou imprime um valor.

Uso:
  make_sfo.py --get CONTENT_ID
  make_sfo.py --out build/pkg/sce_sys/param.sfo --pkgtool /caminho/PkgTool.Core
"""
import argparse, os, subprocess, sys
import xml.etree.ElementTree as ET

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
XML = os.path.join(ROOT, "sfo.xml")


def load():
    entries = []
    for p in ET.parse(XML).getroot().findall("param"):
        entries.append((p.get("key"), p.get("type"), p.get("maxsize"), (p.text or "").strip()))
    return entries


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--get")
    ap.add_argument("--out")
    ap.add_argument("--pkgtool")
    a = ap.parse_args()
    entries = load()

    if a.get:
        for k, _, _, v in entries:
            if k == a.get:
                print(v)
                return 0
        print(f"chave {a.get} nao existe em sfo.xml", file=sys.stderr)
        return 1

    if not (a.out and a.pkgtool):
        ap.error("use --get CHAVE ou --out + --pkgtool")

    cid = dict((k, v) for k, _, _, v in entries).get("CONTENT_ID", "")
    tid = dict((k, v) for k, _, _, v in entries).get("TITLE_ID", "")
    if len(cid) != 36 or not tid or tid not in cid:
        print(f"CONTENT_ID invalido ({cid!r}): precisa ter 36 chars e conter o TITLE_ID", file=sys.stderr)
        return 1

    os.makedirs(os.path.dirname(os.path.abspath(a.out)), exist_ok=True)
    if os.path.exists(a.out):
        os.remove(a.out)

    def run(*args):
        print("+", " ".join(args), flush=True)
        subprocess.run(args, check=True)

    run(a.pkgtool, "sfo_new", a.out)
    for key, typ, maxsize, val in entries:
        run(a.pkgtool, "sfo_setentry", a.out, key, "--type", typ, "--maxsize", maxsize, "--value", val)
    return 0


if __name__ == "__main__":
    sys.exit(main())
