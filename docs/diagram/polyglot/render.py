"""Render editable Mermaid files to SVG/PNG using a local Mermaid bundle and Chrome.

No network requests or application/database access. Example from repository root:
python docs/diagram/polyglot/render.py --mermaid-js /path/to/mermaid.min.js
Requires Chrome/Chromium and Pillow; Mermaid JS must already exist locally.
"""

import argparse
import base64
import html
import json
import re
import shutil
import subprocess
import tempfile
import xml.etree.ElementTree as ET
from pathlib import Path

HERE = Path(__file__).resolve().parent
DEFAULT_JS = Path(
    "/opt/antigravity/resources/app/node_modules/mermaid/dist/mermaid.min.js"
)
TITLES = {
    "01": "ERD khái niệm — nghiệp vụ và media",
    "02": "Use case — các vai trò và chức năng hiện có",
    "03": "DFD mức 0 — sơ đồ ngữ cảnh",
    "04": "DFD mức 1 — phân rã hệ thống",
    "05": "DFD mức 2 — 2.0 Tin bán, media và tìm kiếm",
    "06": "DFD mức 2 — 3.0 Giỏ hàng, đặt hàng và thanh toán",
    "07": "DFD mức 2 — 5.0 Seed, đồng bộ và vận hành",
    "08": "Kiến trúc tổng quát — bucket v2 polyglot",
    "09": "Class Diagram — tổ chức JSON/BSON trong MongoDB",
    "10": "Class Diagram — JSON sản phẩm và object nhúng",
    "11": "Neo4j — luồng projection và truy vấn trong hệ thống",
    "12": "Sơ đồ phân tán — OldShop trên máy A và máy ảo B",
    "13": "Phân mảnh ngang — sản phẩm theo bucket người bán",
    "14": "Phân mảnh dọc — dữ liệu người dùng trong PostgreSQL",
}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--mermaid-js", type=Path, default=DEFAULT_JS)
    parser.add_argument("--only", help="Optional source stem prefix, e.g. 08")
    parser.add_argument("--date", default="27/11/2026", help="Source inspection date printed on PNG")
    parser.add_argument(
        "--chrome", default=shutil.which("google-chrome") or shutil.which("chromium")
    )
    args = parser.parse_args()
    if not args.chrome or not args.mermaid_js.is_file():
        parser.error("Cần Chrome/Chromium và đường dẫn bundle Mermaid JS đã cài cục bộ")
    with tempfile.TemporaryDirectory(prefix="oldshop-diagrams-") as tmp:
        temp = Path(tmp)
        for source in sorted(HERE.glob("*.mmd")):
            if args.only and not source.stem.startswith(args.only):
                continue
            title = TITLES[source.name[:2]]
            page = temp / "render.html"
            page.write_text(
                '<!doctype html><html><meta charset="utf-8"><body>'
                '<script src="' + args.mermaid_js.resolve().as_uri() + '"></script>'
                '<script>mermaid.initialize({startOnLoad:false,securityLevel:"strict",'
                'theme:"base",fontFamily:"DejaVu Sans,Arial,sans-serif",'
                'themeVariables:{primaryColor:"#e8f1ff",primaryTextColor:"#14253c",'
                'primaryBorderColor:"#3972a8",lineColor:"#536985",fontSize:"16px"},'
                'flowchart:{htmlLabels:true,curve:"linear",nodeSpacing:36,rankSpacing:60},'
                "er:{useMaxWidth:false,entityPadding:16}});"
                'mermaid.render("diagram",'
                + json.dumps(source.read_text())
                + ").then(r=>{"
                'let out=document.createElement("pre");out.id="result";'
                'let holder=document.createElement("div");holder.innerHTML=r.svg;'
                'let xml=new XMLSerializer().serializeToString(holder.querySelector("svg"));'
                "out.textContent=btoa(unescape(encodeURIComponent(xml)));document.body.append(out);"
                '}).catch(e=>{let p=document.createElement("pre");p.id="failure";'
                "p.textContent=String(e);document.body.append(p)});</script></body></html>"
            )
            common = [
                args.chrome,
                "--headless",
                "--no-sandbox",
                "--disable-gpu",
                "--disable-dev-shm-usage",
                "--allow-file-access-from-files",
                "--no-first-run",
                "--disable-background-networking",
                f"--user-data-dir={temp / 'chrome'}",
            ]
            result = subprocess.run(
                common + ["--virtual-time-budget=15000", "--dump-dom", page.as_uri()],
                check=True,
                capture_output=True,
                text=True,
                timeout=60,
            )
            match = re.search(r'<pre id="result">([^<]+)</pre>', result.stdout)
            if not match:
                error = re.search(
                    r'<pre id="failure">(.*?)</pre>', result.stdout, re.DOTALL
                )
                raise RuntimeError(
                    f"{source.name}: {html.unescape(error[1]) if error else result.stdout[-2000:]}"
                )
            svg_text = base64.b64decode(match[1]).decode()
            # XML-only SVG files can be viewed and embedded independently of Mermaid JS.
            root = ET.fromstring(svg_text)
            box = [float(n) for n in root.attrib["viewBox"].split()]
            svg_path = source.with_suffix(".svg")
            svg_path.write_text(svg_text)
            width = min(6000, max(1200, round(box[2]) + 64))
            height = round(box[3] * (width - 64) / box[2]) + 126
            preview = temp / "preview.html"
            preview.write_text(
                '<!doctype html><html><meta charset="utf-8"><style>'
                "body{margin:0;padding:24px 32px;background:white;font-family:DejaVu Sans,Arial,sans-serif;"
                "color:#14253c;box-sizing:border-box}h1{font-size:25px;margin:0 0 8px}"
                "p{font-size:14px;margin:0 0 16px;color:#536985}img{width:100%;display:block}"
                "</style><body><h1>" + html.escape(title) + "</h1>"
                "<p>Old Shop · source hiện tại · " + html.escape(args.date)
                + " · xem chú giải trong README.md</p>"
                '<img src="' + svg_path.as_uri() + '"></body></html>'
            )
            subprocess.run(
                common
                + [
                    f"--window-size={width},{height}",
                    "--hide-scrollbars",
                    "--force-device-scale-factor=1",
                    "--virtual-time-budget=2000",
                    f"--screenshot={source.with_suffix('.png')}",
                    preview.as_uri(),
                ],
                check=True,
                capture_output=True,
                timeout=60,
            )
            from PIL import Image

            with Image.open(source.with_suffix(".png")) as png:
                if png.size != (width, height):
                    raise RuntimeError(f"Unexpected image dimensions: {png.size}")
            print(f"{source.stem}: SVG + PNG ({width} x {height})", flush=True)


if __name__ == "__main__":
    main()
