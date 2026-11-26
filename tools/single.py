"""single.py — the whole machine as one HTML file.

    python3 -I tools/single.py host/index.html host/host.js build/web/vm.wasm [EDITION] > out.html

The page's <script src="host.js"> is replaced by the script itself, preceded
by the WebAssembly module as base64 (BALLOON_WASM) and, when given, the edition
to start (BALLOON_EDITION: "smalltalk" or "star"). The result works from disk or
from any plain web host.
"""
import base64
import json
import sys


def main():
    html_path, js_path, wasm_path = sys.argv[1:4]
    edition = sys.argv[4] if len(sys.argv) > 4 else None
    with open(html_path, encoding="utf-8") as f:
        html = f.read()
    with open(js_path, encoding="utf-8") as f:
        js = f.read()
    with open(wasm_path, "rb") as f:
        wasm = base64.b64encode(f.read()).decode("ascii")
    tag = '<script src="host.js"></script>'
    if tag not in html:
        sys.exit(f"{html_path}: no {tag}")
    prelude = f"const BALLOON_WASM = {json.dumps(wasm)};\n"
    if edition:
        prelude += f"const BALLOON_EDITION = {json.dumps(edition)};\n"
    sys.stdout.write(html.replace(tag, "<script>\n" + prelude + js.replace("</script", "<\\/script") + "</script>"))


if __name__ == "__main__":
    main()
