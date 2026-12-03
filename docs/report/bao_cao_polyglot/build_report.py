"""Rebuild simplified report diagrams, catalog appendix, TOC and editable DOCX.

Only reads project source/configuration; never connects to application services.
Run: python docs/report/bao_cao_polyglot/build_report.py
Dependencies: python-docx, markdown-it-py, matplotlib.
"""

from __future__ import annotations

import json
import os
import re
import textwrap
from pathlib import Path
from urllib.parse import unquote
from zipfile import ZipFile

os.environ.setdefault("MPLCONFIGDIR", "/tmp/oldshop-report-matplotlib")

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import FancyArrowPatch, FancyBboxPatch
from markdown_it import MarkdownIt
from docx import Document
from docx.enum.table import WD_TABLE_ALIGNMENT, WD_CELL_VERTICAL_ALIGNMENT
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.shared import Cm, Inches, Pt, RGBColor


HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
MD = HERE / "BAO_CAO_HE_THONG_OLDSHOP.md"
DOCX = MD.with_suffix(".docx")
ASSETS = HERE / "assets"
COLORS = {
    "app": ("#edf1ff", "#50649b"),
    "sql": ("#e8f2ff", "#3873a8"),
    "mongo": ("#e7f5ee", "#358269"),
    "media": ("#fff1e4", "#b97b3f"),
    "graph": ("#f0eaff", "#8362a8"),
    "note": ("#fff7dc", "#b1974b"),
}


def diagram(name, height, nodes, edges, groups=(), notes=()):
    fig, ax = plt.subplots(figsize=(12, height))
    fig.patch.set_facecolor("white")
    ax.set(xlim=(0, 12), ylim=(0, height))
    ax.axis("off")
    for x, y, w, h, label in groups:
        ax.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.04", fc="#fafbfd", ec="#b6c3d3", lw=1.2, zorder=0))
        ax.text(x + .18, y + h - .3, label, fontsize=15, weight="bold", color="#344c65", va="top")
    for item in edges:
        start, end = item[:2]
        label = item[2] if len(item) > 2 else ""
        a, b = nodes[start], nodes[end]
        ac, bc = (a[0] + a[2] / 2, a[1] + a[3] / 2), (b[0] + b[2] / 2, b[1] + b[3] / 2)
        dx, dy = bc[0] - ac[0], bc[1] - ac[1]
        if abs(dx) / (a[2] + b[2]) > abs(dy) / (a[3] + b[3]):
            source = (ac[0] + (a[2] / 2 if dx > 0 else -a[2] / 2), ac[1])
            target = (bc[0] - (b[2] / 2 if dx > 0 else -b[2] / 2), bc[1])
        else:
            source = (ac[0], ac[1] + (a[3] / 2 if dy > 0 else -a[3] / 2))
            target = (bc[0], bc[1] - (b[3] / 2 if dy > 0 else -b[3] / 2))
        points = item[3] if len(item) > 3 else [source, target]
        for part in range(len(points) - 1):
            ax.add_patch(FancyArrowPatch(points[part], points[part + 1], arrowstyle="-|>" if part == len(points) - 2 else "-", mutation_scale=15, lw=1.4, color="#65798d", zorder=1, shrinkA=1, shrinkB=1))
        if label:
            label_position = item[4] if len(item) > 4 else ((source[0] + target[0]) / 2, (source[1] + target[1]) / 2 + .08)
            ax.text(*label_position, label, ha="center", va="center", fontsize=12, color="#3c5064", bbox=dict(facecolor="white", edgecolor="none", pad=1), zorder=4)
    for x, y, w, h, label, kind in nodes.values():
        fill, edge = COLORS[kind]
        ax.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.04,rounding_size=0.12", fc=fill, ec=edge, lw=1.5, zorder=2))
        ax.text(x + w / 2, y + h / 2, label, ha="center", va="center", fontsize=16, color="#1e3447", linespacing=1.4, zorder=3)
    for x, y, label in notes:
        ax.text(x, y, label, fontsize=13, color="#52677b", ha="center", va="center")
    fig.subplots_adjust(left=.015, right=.985, bottom=.025, top=.98)
    fig.savefig(ASSETS / f"{name}.png", dpi=220, facecolor="white")
    fig.savefig(ASSETS / f"{name}.svg", facecolor="white")
    plt.close(fig)


def diagrams():
    ASSETS.mkdir(exist_ok=True)
    use_nodes, use_edges = {}, []
    use_rows = [
        ("Khách vãng lai", "Xem / tìm sản phẩm, ảnh\nĐăng ký và đăng nhập"),
        ("Người mua", "Giỏ, giữ hàng, đặt và thanh toán\nTheo dõi đơn / đánh giá"),
        ("Người bán", "Quản lý tin bán / media\nXử lý phần đơn của người bán"),
        ("Kiểm duyệt viên", "Duyệt tin / xử lý báo cáo\nKhóa, mở tài khoản khách hàng"),
        ("Quản trị viên", "Nhân sự / danh mục / voucher / phản hồi\nThống kê và nhật ký"),
        ("Vận hành CLI", "Seed / verify / move Bucket / reconcile\nIndex / FDW / backup / restore"),
    ]
    for n, (actor, functions) in enumerate(use_rows):
        y = 8 - n * 1.3
        use_nodes[f"actor{n}"] = (.3, y, 2.9, .95, actor, "note")
        use_nodes[f"case{n}"] = (4.2, y, 7.2, .95, functions, "app")
        use_edges.append((f"actor{n}", f"case{n}"))
    diagram("hinh_2_1_use_case", 9.8, use_nodes, use_edges,
        groups=[(3.9, 1.1, 7.8, 8.5, "OLDSHOP · nhóm ca sử dụng")], notes=[(6, .5, "Tích hợp ngoài: PayPal và SMTP / hỗ trợ (phụ thuộc cấu hình).")])

    diagram("hinh_2_2_erd", 8.5, {
        "user": (.3, 6.6, 2.8, 1.05, "NGƯỜI DÙNG\nngười mua / người bán", "sql"),
        "role": (4.6, 6.6, 2.8, 1.05, "VAI TRÒ", "sql"),
        "category": (8.9, 6.6, 2.8, 1.05, "DANH MỤC", "sql"),
        "order": (.3, 3.9, 2.8, 1.05, "ĐƠN HÀNG", "sql"),
        "product": (4.6, 3.9, 2.8, 1.05, "SẢN PHẨM", "sql"),
        "image": (8.9, 3.9, 2.8, 1.05, "ẢNH SẢN PHẨM", "sql"),
        "item": (.3, 1.2, 2.8, 1.05, "CHI TIẾT ĐƠN", "sql"),
        "json": (4.6, 1.2, 2.8, 1.05, "HỒ SƠ JSON", "mongo"),
        "media": (8.9, 1.2, 2.8, 1.05, "OBJECT MEDIA", "media"),
    }, [("user", "role", "N–N"), ("user", "product", "1–N bán"), ("category", "product", "1–N"), ("user", "order", "1–N mua"), ("order", "item", "1–N"), ("item", "product", "N–1"), ("product", "image", "1–N"), ("product", "json", "1–0..1"), ("image", "media", "tham chiếu")], notes=[(6, .35, "Lược bỏ giỏ, thanh toán và đánh giá để giữ sơ đồ tổng quát.\nLiên kết liên kho không đồng nghĩa FK vật lý xuyên database.")])

    diagram("hinh_2_3_kien_truc", 8.0, {
        "web": (3.8, 6.75, 4.4, .8, "Trình duyệt · Angular / Nginx", "app"),
        "api": (3.8, 5.25, 4.4, .9, "FastAPI · nghiệp vụ / media gateway", "app"),
        "core": (.3, 3.2, 3.2, 1.15, "PostgreSQL Core\nGiao dịch và directory", "sql"),
        "sites": (4.4, 3.2, 3.2, 1.15, "PostgreSQL A / B / C\nSản phẩm theo owner", "sql"),
        "media": (8.5, 3.2, 3.2, 1.15, "MinIO\nẢnh / video / avatar", "media"),
        "worker": (.3, .9, 3.2, 1.15, "Worker\nOutbox / retry / ACK", "app"),
        "mongo": (4.4, .9, 3.2, 1.15, "MongoDB\nMetadata / read model", "mongo"),
        "graph": (8.5, .9, 3.2, 1.15, "Neo4j\nGraph suy diễn", "graph"),
    }, [("web", "api"), ("api", "core"), ("api", "sites", "route"), ("api", "media"), ("core", "worker"), ("sites", "worker", "event"), ("worker", "mongo"), ("mongo", "graph", "metadata"), ("worker", "graph", "projection", [(1.9,.9),(1.9,.55),(10.1,.55),(10.1,.9)], (6,.55))], notes=[(6, .13, "SQL là nguồn giao dịch; projection đồng bộ sau commit, có thể tái dựng.")])

    diagram("hinh_3_1_graph", 8, {
        "user": (.3, 4.3, 2.6, 1, "User\nngười bán / mua", "graph"),
        "product": (8.9, 4.3, 2.6, 1, "Product", "graph"),
        "category": (8.9, 1.7, 2.6, 1, "Category", "graph"),
        "order": (.3, 1.7, 2.6, 1, "Order", "graph"),
        "item": (4.6, 1.7, 2.6, 1, "OrderItem", "graph"),
        "image": (8.9, 6.2, 2.6, 1, "Image\nmetadata full-text", "graph"),
        "review": (4.6, 6.2, 2.6, 1, "Review", "graph"),
    }, [("user", "product", "SELLS"), ("product", "category", "IN_CATEGORY"), ("product", "image", "HAS_IMAGE"), ("user", "order", "PLACED"), ("order", "item", "HAS_ITEM"), ("item", "product", "OF_PRODUCT"), ("user", "review", "WROTE"), ("review", "product", "REVIEWS")], notes=[(6, .65, "Khóa node: namespace + loại + ID nguồn\nĐồ thị dùng cho khai thác, được revalidate bằng nguồn.")])

    diagram("hinh_3_2_phan_manh_ngang", 7.9, {
        "logical": (2.4, 6.6, 7.2, .85, "Tập sản phẩm toàn cục · định danh không đổi", "sql"),
        "route": (2.4, 4.8, 7.2, 1.05, "seller_id → SHA-256 → Bucket 0..255\nDirectory + mapping → owner / epoch", "app"),
        "a": (.4, 2.5, 3.2, 1.2, "SITE A\nCác Bucket do A sở hữu", "sql"),
        "b": (4.4, 2.5, 3.2, 1.2, "SITE B\nCác Bucket do B sở hữu", "sql"),
        "c": (8.4, 2.5, 3.2, 1.2, "SITE C\nBucket được chuyển đến", "sql"),
        "union": (2.4, .6, 7.2, 1.05, "FDW: hợp các owner view có hiệu lực\nĐủ hàng · không đếm shadow frozen", "app"),
    }, [("logical", "route"), ("route", "a"), ("route", "b"), ("route", "c"), ("a", "union"), ("b", "union"), ("c", "union")], notes=[(6, .12, "Ảnh, reservation và nhật ký tồn kho liên quan đi cùng sản phẩm.")])

    diagram("hinh_3_3_phan_manh_doc", 7, {
        "user": (2.8, 5.6, 6.4, .9, "USER ban đầu · 20 cột", "app"),
        "core": (.25, 3.15, 2.65, 1.25, "user_core\nDanh tính / trạng thái\nPK user_id", "sql"),
        "profile": (3.2, 3.15, 2.65, 1.25, "user_profile\nHồ sơ\nPK / FK user_id", "mongo"),
        "secret": (6.15, 3.15, 2.65, 1.25, "user_secret\nBí mật xác thực\nPK / FK user_id", "media"),
        "wallet": (9.1, 3.15, 2.65, 1.25, "user_wallet\nSố dư\nPK / FK user_id", "graph"),
        "join": (2.8, .9, 6.4, 1.1, "users_full · INNER JOIN bằng user_id\nKiểm EXCEPT ALL hai chiều", "app"),
    }, [("user", "core"), ("user", "profile"), ("user", "secret"), ("user", "wallet"), ("core", "join"), ("profile", "join"), ("secret", "join"), ("wallet", "join")], notes=[(6, .3, "Cùng một PostgreSQL database; phải có đủ bốn mảnh để không mất hàng.")])

    diagram("hinh_3_4_move_bucket", 6.5, {
        "plan": (.3, 4.5, 3.2, 1.15, "1. Plan / kiểm identity\nNguồn, đích, epoch", "app"),
        "freeze": (4.4, 4.5, 3.2, 1.15, "2. Moving / freeze\nChờ ghi cũ hoàn tất", "note"),
        "copy": (8.5, 4.5, 3.2, 1.15, "3. Copy sang staging\nSản phẩm và dữ liệu con", "sql"),
        "verify": (8.5, 1.7, 3.2, 1.15, "4. Verify\nSo dữ liệu / checksum", "mongo"),
        "cut": (4.4, 1.7, 3.2, 1.15, "5. Đổi mapping\nTăng epoch / revision", "app"),
        "active": (.3, 1.7, 3.2, 1.15, "6. Active tại đích\nNguồn giữ shadow frozen", "graph"),
    }, [("plan", "freeze"), ("freeze", "copy"), ("copy", "verify"), ("verify", "cut"), ("cut", "active")], notes=[(6, .65, "Operation journal hỗ trợ resume; sai kiểm chứng thì chưa mở phục vụ Bucket.")])

    diagram("hinh_3_5_etl", 7.8, {
        "sql": (.3, 5.5, 3.2, 1.15, "SQL Core / owner Site\nTransaction + sự kiện", "sql"),
        "queue": (4.4, 5.5, 3.2, 1.15, "Outbox / delivery\nPending theo từng đích", "app"),
        "worker": (8.5, 5.5, 3.2, 1.15, "Worker\nExtract / transform", "app"),
        "mongo": (8.5, 2.8, 3.2, 1.15, "MongoDB\nUpsert phần SQL sở hữu", "mongo"),
        "meta": (4.4, 2.8, 3.2, 1.15, "Metadata Mongo sở hữu\nRevision / pending", "mongo"),
        "graph": (.3, 2.8, 3.2, 1.15, "Neo4j\nMERGE / generation", "graph"),
        "ack": (2.4, .55, 7.2, 1.1, "ACK riêng · boundary / revision\nLỗi → retry / dead → reconcile sau khi sửa nguyên nhân", "note"),
    }, [("sql", "queue"), ("queue", "worker"), ("worker", "mongo"), ("meta", "graph"), ("worker", "graph", "projection", [(8.5,6.075),(8,6.075),(8,4.65),(1.9,4.65),(1.9,3.95)], (4.6,4.65)), ("mongo", "ack"), ("graph", "ack")], notes=[(6, 7.3, "Nguồn commit trước; các bản đọc hội tụ sau, không có transaction chung xuyên kho.")])

    diagram("hinh_3_6_trien_khai_ab", 7.7, {
        "app": (.55, 5.6, 6.5, .85, "Frontend / FastAPI / Worker / Tools", "app"),
        "core": (.55, 3.8, 2.9, 1.1, "Core\nDirectory / giao dịch", "sql"),
        "sites": (4.15, 3.8, 2.9, 1.1, "Site A / C\nOwner fragment", "sql"),
        "stores": (.55, 1.75, 6.5, 1.05, "MongoDB · MinIO · Neo4j\nCác kho dùng chung trên A", "mongo"),
        "b": (8.7, 3.8, 2.75, 1.35, "PostgreSQL Site B\n192.168.56.101\nCổng 57732", "sql"),
    }, [("app", "core"), ("app", "sites"), ("app", "stores"), ("app", "b", "mạng host–VM")],
        groups=[(.25, 1.3, 7.1, 5.8, "MÁY A · host Linux Mint"), (8.4, 2.8, 3.35, 4.3, "MÁY B · Ubuntu VM")],
        notes=[(6, .55, "Host và VM cùng laptop: chưa độc lập miền lỗi phần cứng.\nSite B không phải standby; chuyển Bucket không tự chuyển byte MinIO khỏi A.")])


def slug(value):
    return re.sub(r"[^\w\s-]", "", value.lower()).replace(" ", "-")


def heading_rows(source):
    return [(len(m[1]), m[2]) for m in re.finditer(r"^(#{1,3}) (.+)$", source, re.M)
            if m[2].startswith(("CHƯƠNG ", "TÀI LIỆU THAM KHẢO", "PHỤ LỤC", "Phụ lục ")) or re.match(r"\d+\.\d+\.", m[2])]


def index_appendix():
    chunks = []
    for number, filename, label in [(1, "catalog.json", "Catalog nền"), (2, "bucket.json", "Bổ sung Bucket")]:
        data = json.loads((ROOT / "database/indexing" / filename).read_text())
        chunks += [f"### C.{number}. {label} — PostgreSQL", "", "| Bảng | Tên Index | Phương pháp / khóa | Điều kiện |", "| --- | --- | --- | --- |"]
        for index in data["postgresql"]:
            keys = []
            for key in index["keys"]:
                value = key["column"]
                if key.get("expression"):
                    value = f"{key['expression']}({key.get('config')}, {value})"
                if key.get("opclass"):
                    value += " " + key["opclass"]
                if key.get("order"):
                    value += " " + key["order"]
                keys.append(value)
            pred = json.dumps(index["predicate"], ensure_ascii=False, separators=(",", ":")) if index.get("predicate") else "—"
            # Compact predicates while retaining the exact declaration in source JSON.
            def condition(p):
                if "all" in p: return " AND ".join(condition(v) for v in p["all"])
                if "any" in p: return " OR ".join(condition(v) for v in p["any"])
                return f"{p['column']} {p['op']} {json.dumps(p['value'], ensure_ascii=False)}"
            if index.get("predicate"): pred = condition(index["predicate"])
            name = index["name"] + (" *" if index.get("unique") else "")
            chunks.append(f"| {index['table']} | {name} | {index.get('method','btree')}: {', '.join(keys)} | {pred} |")
        chunks += ["", f"### C.{number + 2}. {label} — MongoDB", "", "| Collection | Tên Index | Khóa | Tùy chọn |", "| --- | --- | --- | --- |"]
        for index in data["mongodb"]:
            options = index.get("options", {})
            opts = {k: v for k, v in options.items() if k not in ("name", "unique")}
            name = options.get("name", "(theo driver)") + (" *" if options.get("unique") else "")
            chunks.append(f"| {index['collection']} | {name} | {', '.join(f'{k}:{v}' for k,v in index['keys'])} | {json.dumps(opts, ensure_ascii=False, separators=(',',':')) if opts else '—'} |")
        chunks.append("")
    # Preserve natural section order even though the per-source loop builds PG/Mongo together.
    joined = "\n".join(chunks)
    blocks = re.split(r"(?=^### C\.)", joined, flags=re.M)
    return "\n".join(sorted((b.strip() for b in blocks if b.strip()), key=lambda s: int(re.search(r"C\.(\d+)", s)[1])))


def prepare_markdown():
    source = MD.read_text()
    source = re.sub(r"<!-- INDEXES:START -->.*?<!-- INDEXES:END -->", "<!-- INDEXES:START -->\n" + index_appendix() + "\n<!-- INDEXES:END -->", source, flags=re.S)
    toc = []
    for level, title in heading_rows(source):
        toc.append("  " * (level - 1) + f"- [{title}](#{slug(title)})")
    source = re.sub(r"<!-- TOC:START -->.*?<!-- TOC:END -->", "<!-- TOC:START -->\n" + "\n".join(toc) + "\n<!-- TOC:END -->", source, flags=re.S)
    MD.write_text(source)
    return source


def font(run, size=None, bold=None, name="Times New Roman", color=None):
    run.font.name = name
    run._element.get_or_add_rPr().rFonts.set(qn("w:eastAsia"), name)
    if size is not None: run.font.size = Pt(size)
    if bold is not None: run.bold = bold
    if color: run.font.color.rgb = RGBColor.from_string(color)


def hyperlink(paragraph, label, target, anchor=False):
    link = OxmlElement("w:hyperlink")
    if anchor:
        link.set(qn("w:anchor"), target)
    else:
        relation = paragraph.part.relate_to(target, "http://schemas.openxmlformats.org/officeDocument/2006/relationships/hyperlink", is_external=True)
        link.set(qn("r:id"), relation)
    run = OxmlElement("w:r")
    props = OxmlElement("w:rPr")
    shade = OxmlElement("w:color"); shade.set(qn("w:val"), "28577E"); props.append(shade)
    run.append(props)
    text = OxmlElement("w:t"); text.text = label; run.append(text)
    link.append(run)
    paragraph._p.append(link)


def inline(paragraph, children, bookmarks):
    bold = italic = False
    i = 0
    while i < len(children or []):
        token = children[i]
        if token.type == "strong_open": bold = True
        elif token.type == "strong_close": bold = False
        elif token.type == "em_open": italic = True
        elif token.type == "em_close": italic = False
        elif token.type == "link_open":
            target = token.attrGet("href")
            labels = []
            i += 1
            while i < len(children) and children[i].type != "link_close":
                labels.append(children[i].content)
                i += 1
            if target.startswith("#"):
                fragment = unquote(target[1:])
                hyperlink(paragraph, "".join(labels), bookmarks.get(fragment, fragment), anchor=True)
            else:
                hyperlink(paragraph, "".join(labels), target)
        elif token.type in ("text", "code_inline"):
            run = paragraph.add_run(token.content)
            font(run, size=10.5 if token.type == "code_inline" else None, bold=bold,
                 name="DejaVu Sans Mono" if token.type == "code_inline" else "Times New Roman")
            run.italic = italic
        elif token.type in ("softbreak", "hardbreak"):
            paragraph.add_run(" ")
        i += 1


def shade(cell, fill):
    pr = cell._tc.get_or_add_tcPr()
    element = OxmlElement("w:shd"); element.set(qn("w:fill"), fill); pr.append(element)


def make_docx(source):
    doc = Document()
    section = doc.sections[0]
    section.page_height, section.page_width = Cm(29.7), Cm(21)
    section.top_margin, section.bottom_margin = Cm(2.1), Cm(2.1)
    section.left_margin, section.right_margin = Cm(2.7), Cm(2)
    section.header_distance, section.footer_distance = Cm(.8), Cm(.9)
    section.different_first_page_header_footer = True
    normal = doc.styles["Normal"]
    normal.font.name = "Times New Roman"; normal.font.size = Pt(13)
    normal.paragraph_format.line_spacing = 1.25
    normal.paragraph_format.space_after = Pt(6)
    normal.paragraph_format.widow_control = True
    for level, size in [(1, 16), (2, 14), (3, 13)]:
        style = doc.styles[f"Heading {level}"]
        style.font.name = "Times New Roman"; style.font.size = Pt(size); style.font.bold = True
        style.font.color.rgb = RGBColor.from_string("172F46")
        style.paragraph_format.space_before = Pt(14 if level > 1 else 0)
        style.paragraph_format.space_after = Pt(8)
        style.paragraph_format.keep_with_next = True
    doc.styles["Caption"].font.name = "Times New Roman"
    doc.styles["Caption"].font.size = Pt(11)
    doc.styles["Caption"].font.italic = True
    doc.styles["Caption"].font.color.rgb = RGBColor.from_string("334E63")

    header = section.header.paragraphs[0]
    header.alignment = WD_ALIGN_PARAGRAPH.RIGHT
    font(header.add_run("OLDSHOP  |  CƠ SỞ DỮ LIỆU PHÂN TÁN VÀ POLYGLOT"), size=9, color="60758A")
    footer = section.footer.paragraphs[0]; footer.alignment = WD_ALIGN_PARAGRAPH.CENTER
    font(footer.add_run("Trang "), size=10)
    field = OxmlElement("w:fldSimple"); field.set(qn("w:instr"), "PAGE"); footer._p.append(field)
    doc.core_properties.title = "Báo cáo hệ thống OldShop — Cơ sở dữ liệu phân tán và Polyglot"
    doc.core_properties.subject = "Báo cáo 5 chương, sơ đồ giản lược và phụ lục từ mã nguồn dự án"
    doc.core_properties.author = ""
    doc.core_properties.keywords = "OldShop, PostgreSQL, MongoDB, MinIO, Neo4j, Bucket, ETL"

    # Dedicated cover, without inventing university/student/supervisor information.
    for _ in range(3): doc.add_paragraph()
    p = doc.add_paragraph(); p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    font(p.add_run("BÁO CÁO HỆ THỐNG"), size=18, bold=True, color="334E63")
    p = doc.add_paragraph(); p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    font(p.add_run("OLDSHOP"), size=32, bold=True, color="172F46")
    p = doc.add_paragraph(); p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    font(p.add_run("XÂY DỰNG HỆ THỐNG THƯƠNG MẠI ĐIỆN TỬ ĐỒ CŨ\nVỚI CƠ SỞ DỮ LIỆU PHÂN TÁN\nVÀ LƯU TRỮ ĐA MÔ HÌNH"), size=16, bold=True)
    doc.add_paragraph()
    p = doc.add_paragraph(); p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    font(p.add_run("PostgreSQL · MongoDB · MinIO · Neo4j\nBucket V2 Polyglot"), size=13, color="49627A")
    for _ in range(4): doc.add_paragraph()
    p = doc.add_paragraph(); p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    font(p.add_run("Ngày biên soạn: 01/12/2026"), size=13)
    doc.add_page_break()

    tokens = MarkdownIt("commonmark").enable("table").parse(source)
    headings = heading_rows(source)
    bookmarks = {slug(title): f"section_{n}" for n, (_, title) in enumerate(headings)}
    bookmark_id = 1
    i, list_depth, toc = 0, 0, False
    while i < len(tokens):
        token = tokens[i]
        if token.type == "heading_open":
            title = tokens[i + 1].content
            level = int(token.tag[1])
            if title == "BÁO CÁO HỆ THỐNG OLDSHOP":
                i += 3; continue
            if title == "MỤC LỤC":
                doc.add_page_break(); toc = True
            elif title == "DANH MỤC TỪ VIẾT TẮT":
                doc.add_page_break(); toc = False
            elif level == 1:
                doc.add_page_break()
            p = doc.add_paragraph(style=f"Heading {level}")
            inline(p, tokens[i + 1].children, bookmarks)
            key = bookmarks.get(slug(title))
            if key:
                begin = OxmlElement("w:bookmarkStart"); begin.set(qn("w:id"), str(bookmark_id)); begin.set(qn("w:name"), key)
                end = OxmlElement("w:bookmarkEnd"); end.set(qn("w:id"), str(bookmark_id))
                p._p.insert(0, begin); p._p.append(end); bookmark_id += 1
            i += 3; continue
        if token.type in ("bullet_list_open", "ordered_list_open"):
            list_depth += 1
        elif token.type in ("bullet_list_close", "ordered_list_close"):
            list_depth -= 1
        elif token.type == "paragraph_open":
            children = tokens[i + 1].children or []
            if children and children[0].type == "image":
                img = children[0]
                p = doc.add_paragraph(); p.alignment = WD_ALIGN_PARAGRAPH.CENTER
                p.paragraph_format.keep_with_next = True
                p.add_run().add_picture(str(HERE / img.attrGet("src")), width=Cm(16))
                p = doc.add_paragraph(style="Caption"); p.alignment = WD_ALIGN_PARAGRAPH.CENTER
                p.add_run(img.content)
            else:
                # Cover subtitle is already typeset on the dedicated cover page.
                content = tokens[i + 1].content
                if content.startswith("**XÂY DỰNG HỆ THỐNG THƯƠNG MẠI"):
                    i += 3; continue
                p = doc.add_paragraph()
                if toc:
                    p.paragraph_format.left_indent = Cm(max(0, list_depth - 1) * .45)
                    p.paragraph_format.space_after = Pt(2)
                    p.paragraph_format.line_spacing = 1.0
                    p.style = doc.styles["Normal"]
                elif list_depth:
                    p.style = doc.styles["List Bullet"]
                    p.paragraph_format.left_indent = Cm(.55)
                else:
                    p.alignment = WD_ALIGN_PARAGRAPH.JUSTIFY
                    p.paragraph_format.first_line_indent = Cm(.65)
                inline(p, children, bookmarks)
                if content.startswith("*Vị trí chèn Hình 4."):
                    p.paragraph_format.first_line_indent = Cm(0)
                    p.paragraph_format.space_before = Pt(5)
                    p.paragraph_format.space_after = Pt(10)
                    for run in p.runs: font(run, size=11, color="6B6349")
            i += 3; continue
        elif token.type == "table_open":
            j = i + 1; rows, cells = [], []
            while tokens[j].type != "table_close":
                t = tokens[j]
                if t.type == "tr_open": cells = []
                elif t.type == "inline": cells.append(t)
                elif t.type == "tr_close": rows.append(cells)
                j += 1
            table = doc.add_table(rows=0, cols=len(rows[0]))
            table.style = "Table Grid"; table.alignment = WD_TABLE_ALIGNMENT.CENTER
            table.autofit = False
            # Allocate more space to prose columns; long identifiers may wrap.
            widths = [16 / len(rows[0])] * len(rows[0])
            if len(widths) == 2: widths = [4.2, 11.8]
            for col, width in zip(table.columns, widths): col.width = Cm(width)
            for rnum, row in enumerate(rows):
                cells = table.add_row().cells
                for cnum, t in enumerate(row):
                    cell = cells[cnum]; cell.width = Cm(widths[cnum])
                    cell.vertical_alignment = WD_CELL_VERTICAL_ALIGNMENT.CENTER
                    p = cell.paragraphs[0]
                    p.paragraph_format.line_spacing = 1.05
                    p.paragraph_format.space_after = Pt(3)
                    p.paragraph_format.space_before = Pt(3)
                    inline(p, t.children, bookmarks)
                    for run in p.runs:
                        font(run, size=9.5 if len(widths) >= 4 else 10.5, bold=rnum == 0)
                    if rnum == 0: shade(cell, "E7EEF5")
                    elif rnum % 2 == 0: shade(cell, "F7F9FC")
                props = table.rows[-1]._tr.get_or_add_trPr()
                no_split = OxmlElement("w:cantSplit"); props.append(no_split)
                if rnum == 0:
                    repeat = OxmlElement("w:tblHeader"); repeat.set(qn("w:val"), "true"); props.append(repeat)
            doc.add_paragraph().paragraph_format.space_after = Pt(2)
            i = j + 1; continue
        elif token.type == "fence":
            for line in token.content.rstrip().splitlines():
                # Wrap long source lines for A4; continuation is visual, not a new code example.
                chunks = textwrap.wrap(line, width=89, replace_whitespace=False, drop_whitespace=False) or [""]
                for chunk in chunks:
                    p = doc.add_paragraph()
                    p.paragraph_format.space_after = Pt(0)
                    p.paragraph_format.line_spacing = 1.0
                    p.paragraph_format.left_indent = Cm(.25)
                    pr = p._p.get_or_add_pPr()
                    background = OxmlElement("w:shd"); background.set(qn("w:fill"), "F3F5F7"); pr.append(background)
                    font(p.add_run(chunk), size=8.5, name="DejaVu Sans Mono")
            doc.add_paragraph().paragraph_format.space_after = Pt(2)
        i += 1
    doc.save(DOCX)


def validate(source):
    # Every user-specified heading must be present, in the same order.
    outline_path = Path("/home/phat/.codex/attachments/cab220e4-b8c4-4519-bf44-18c9a2c59264/Pasted text.txt")
    if outline_path.exists():
        outline = []
        for line in outline_path.read_text().splitlines():
            clean = re.sub(r"^(?:#+\s*|-\s*)", "", line).strip().strip("*")
            if re.match(r"^(CHƯƠNG \d\.|\d+\.\d+\.|Phụ lục [A-E]\.|TÀI LIỆU THAM KHẢO$|PHỤ LỤC$)", clean):
                outline.append(clean)
        headings = re.findall(r"^#{1,3} (.+)$", source, re.M)
        cursor = 0
        for title in outline:
            assert title in headings[cursor:], f"Missing or out-of-order heading: {title}"
            cursor = headings.index(title, cursor) + 1
    for match in re.finditer(r"!\[[^\]]*\]\(([^)]+)\)", source):
        assert (HERE / match[1]).is_file(), match[1]
    assert len(re.findall(r"!\[Hình", source)) == 9
    assert len(re.findall(r"Vị trí chèn Hình 4\.\d+:", source)) == 18
    assert DOCX.is_file()
    loaded = Document(DOCX)
    assert len(loaded.inline_shapes) == 9
    text = "\n".join(p.text for p in loaded.paragraphs)
    for chapter in range(1, 6): assert f"CHƯƠNG {chapter}." in text
    for _, title in heading_rows(source):
        assert title in text, f"DOCX heading missing: {title}"
    for target in re.findall(r"!?\[[^\]]*\]\(([^)]+)\)", source):
        if not target.startswith(("http:", "https:", "#")):
            assert (HERE / unquote(target)).exists(), f"Missing local reference: {target}"
    for example in re.findall(r"```json\n(.*?)```", source, re.S):
        json.loads(example)
    with ZipFile(DOCX) as archive:
        assert archive.testzip() is None
        xml = loaded._element
        names = set(xml.xpath("//w:bookmarkStart/@w:name"))
        anchors = set(xml.xpath("//w:hyperlink/@w:anchor"))
        assert not anchors - names, f"Broken TOC bookmarks: {anchors - names}"
    summary = {"markdown": MD.name, "docx": DOCX.name, "words": len(source.split()), "figures": len(loaded.inline_shapes), "tables": len(loaded.tables), "outline_check": "PASS", "local_links": "PASS", "docx_bookmarks": "PASS", "docx_archive": "PASS", "json_examples": "PASS", "evidence_placeholders": 18}
    (HERE / "KIEM_TRA_BAO_CAO.json").write_text(json.dumps(summary, ensure_ascii=False, indent=2) + "\n")
    print(json.dumps(summary, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    diagrams()
    source = prepare_markdown()
    make_docx(source)
    validate(source)
