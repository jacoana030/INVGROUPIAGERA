"""Diligencia el Acta de Propiedad Intelectual (Univalle, formato simplificado)
superponiendo texto sobre el PDF original. Uso: python3 llenar_acta.py datos.json original.pdf salida.pdf"""
import json, sys, io
from pypdf import PdfReader, PdfWriter
from reportlab.pdfgen import canvas
from reportlab.pdfbase.pdfmetrics import stringWidth

H = 792
px = lambda v: v * 0.72          # coordenadas medidas a 100 ppp -> puntos
FONT, FS = "Helvetica", 9

def wrap(text, width, fs):
    words, lines, cur = text.split(), [], ""
    for w in words:
        t = (cur + " " + w).strip()
        if stringWidth(t, FONT, fs) <= width: cur = t
        else: lines.append(cur); cur = w
    if cur: lines.append(cur)
    return lines

def put(c, x, ytop, s, fs=FS, center=False, bold=False):
    f = "Helvetica-Bold" if bold else FONT
    c.setFont(f, fs)
    if center: c.drawCentredString(px(x), H - px(ytop), s)
    else: c.drawString(px(x), H - px(ytop), s)

def ctext(c, cx, cy, s, fs=FS, bold=False):
    """Centra s horizontal y verticalmente en el punto (cx, cy), medido a 100 ppp."""
    f = "Helvetica-Bold" if bold else FONT
    c.setFont(f, fs)
    c.drawCentredString(px(cx), H - (px(cy) + 0.718 * fs / 2), s)

def mark(c, cx, cy):
    ctext(c, cx, cy, "X", 11, bold=True)

def cells(c, s, edges, y0, y1):
    """Escribe un carácter por casilla; edges son los bordes verticales medidos."""
    for i, ch in enumerate(s or ""):
        ctext(c, (edges[i] + edges[i + 1]) / 2, (y0 + y1) / 2, ch)

FECHA = [567.5, 595.8, 624.5, 652.8, 681.5, 709.8, 738.5]
CODPROG = [253.8, 282.5, 310.8, 339.5, 367.8]
FILAS = [850.8, 868.2, 885.2, 902.5, 919.5]

def page1(c, d):
    f = d.get("fecha_radicacion") or {}
    if f:
        cells(c, str(f["dia"]).zfill(2) + str(f["mes"]).zfill(2), FECHA[:5], 164.8, 181.8)
        ctext(c, (FECHA[4] + FECHA[5]) / 2, 173.3, str(f["anio"])[:2]); ctext(c, (FECHA[5] + FECHA[6]) / 2, 173.3, str(f["anio"])[2:])
    fac = {"artes": (239.65, 258), "ciencias": (239.65, 282), "administracion": (239.65, 306),
           "salud": (239.65, 330), "socioeconomicas": (439.15, 258), "humanidades": (439.5, 282),
           "ingenieria": (439.5, 306), "educacion": (696, 282), "psicologia": (696, 306)}
    if d.get("facultad"): mark(c, *fac[d["facultad"]])
    cells(c, d.get("codigo_programa"), CODPROG, 346.2, 363.2)
    if d.get("nombre_programa"): put(c, 486, 358, d["nombre_programa"])
    # Título (3 renglones) y objeto (3 renglones)
    for i, l in enumerate(wrap(d.get("titulo", ""), px(705), 10)[:3]):
        put(c, 28, 412 + 20 * i, l, 10, bold=True)
    fs = 8.6
    for i, l in enumerate(wrap(d.get("objeto", ""), px(705), fs)[:4]):
        put(c, 28, 521 + 20 * i, l, fs)
    tipo = {"pregrado": (239.65, 624.7), "maestria": (496.15, 624.7), "doctorado": (724, 625),
            "especializacion": (296.5, 650), "otro": (96, 674)}
    if d.get("tipo_producto"): mark(c, *tipo[d["tipo_producto"]])
    clase = {"individual": (211.15, 737.5), "colectiva": (439.5, 737), "encargo": (696, 737),
             "derivada": (439.5, 760), "otra": (96, 779)}
    if d.get("clase_obra"): mark(c, *clase[d["clase_obra"]])
    for i, a in enumerate(d.get("autores", [])[:4]):
        y0, y1 = FILAS[i], FILAS[i + 1]; cy = (y0 + y1) / 2
        c.setFont(FONT, FS); c.drawString(px(31), H - (px(cy) + 0.718 * FS / 2), a.get("nombre", ""))
        if a.get("nivel"): ctext(c, (481.8 + 510.5) / 2, cy, a["nivel"])
        cod = a.get("codigo") or ""
        if len(cod) > 7:   # códigos nuevos (10 dígitos) no caben en las 7 casillas: se unen las casillas de la fila
            c.setFillColorRGB(1, 1, 1); c.rect(px(540.3), H - px(y1 - 1.5), px(196.7), px(y1 - y0 - 3), stroke=0, fill=1)
            c.setFillColorRGB(0, 0, 0); ctext(c, (538.8 + 738.5) / 2, cy, cod)
        else:
            cells(c, cod, [538.8 + 28.53 * k for k in range(8)], y0, y1)
    ext = d.get("colaboracion_externa")
    if ext is True: mark(c, 239.65, 983.5)
    elif ext is False: mark(c, 410.65, 983.5)
    obs = wrap(d.get("observaciones", ""), px(450), 8)
    first, rest = obs[:1], " ".join(obs[1:])
    for l in first: put(c, 286, 1011, l, 8)
    for i, l in enumerate(wrap(rest, px(710), 8)[:2]): put(c, 28, 1029 + 15 * i, l, 8)

def page2(c, d):
    f = d.get("fecha_firma") or {}
    if f.get("dia"): put(c, 569, 320, str(f["dia"]), center=True)
    if f.get("mes"): put(c, 703, 320, f["mes"], center=True)
    if f.get("anio"): put(c, 64, 334, str(f["anio"])[-2:], center=True)
    slots = [(168, 466), (581, 466), (168, 535), (581, 535)]
    for (x, y), a in zip(slots, d.get("autores", [])):
        if a.get("firma"):   # imagen PNG recortada y con fondo transparente, sobre la línea de firma
            from reportlab.lib.utils import ImageReader
            img = ImageReader(a["firma"]); iw, ih = img.getSize(); h = px(58); w = h * iw / ih
            c.drawImage(img, px(x) - w / 2, H - px(y - 16), w, h, mask="auto")
        put(c, x, y, a.get("nombre", ""), center=True)
        if a.get("documento"): put(c, x, y + 14, a["documento"], 8, center=True)
    if d.get("director_trabajo"): put(c, 168, 642, d["director_trabajo"], center=True)
    if d.get("director_programa"): put(c, 581, 698, d["director_programa"], center=True)

data = json.load(open(sys.argv[1], encoding="utf-8"))
reader, writer = PdfReader(sys.argv[2]), PdfWriter()
for n, page in enumerate(reader.pages):
    buf = io.BytesIO(); c = canvas.Canvas(buf, pagesize=(612, 792))
    (page1 if n == 0 else page2)(c, data); c.save(); buf.seek(0)
    page.merge_page(PdfReader(buf).pages[0]); writer.add_page(page)
writer.write(open(sys.argv[3], "wb"))
