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

def mark(c, cx, cy):
    put(c, cx, cy + 5, "X", 11, center=True, bold=True)

def cells(c, s, x0, w, ytop, n):
    s = (s or "")
    if len(s) <= n:
        for i, ch in enumerate(s): put(c, x0 + w * i + w / 2, ytop, ch, center=True)
    else:
        put(c, x0 + w * n / 2, ytop, s, center=True)

def page1(c, d):
    f = d.get("fecha_radicacion") or {}
    for key, x0 in (("dia", 568), ("mes", 624), ("anio", 682)):
        v = f.get(key)
        if v:
            if key == "anio": cells(c, str(v)[-4:-2], 682, 14, 177, 2); cells(c, str(v)[-2:], 710, 14, 177, 2)
            else: cells(c, str(v).zfill(2), x0, 28.5, 177, 2)
    fac = {"artes": (239.5, 258), "ciencias": (239.5, 282), "administracion": (239.5, 306),
           "salud": (239.5, 330), "socioeconomicas": (439.5, 258), "humanidades": (439.5, 282),
           "ingenieria": (439.5, 306), "educacion": (696, 282), "psicologia": (696, 306)}
    if d.get("facultad"): mark(c, *fac[d["facultad"]])
    cells(c, d.get("codigo_programa"), 254, 28.75, 357, 4)
    if d.get("nombre_programa"): put(c, 486, 358, d["nombre_programa"])
    # Título (3 renglones) y objeto (3 renglones)
    for i, l in enumerate(wrap(d.get("titulo", ""), px(705), 10)[:3]):
        put(c, 28, 412 + 20 * i, l, 10, bold=True)
    fs = 8.6
    for i, l in enumerate(wrap(d.get("objeto", ""), px(705), fs)[:4]):
        put(c, 28, 521 + 20 * i, l, fs)
    tipo = {"pregrado": (239.5, 625), "maestria": (496.5, 625), "doctorado": (724, 625),
            "especializacion": (296.5, 650), "otro": (96, 674)}
    if d.get("tipo_producto"): mark(c, *tipo[d["tipo_producto"]])
    clase = {"individual": (211.5, 737), "colectiva": (439.5, 737), "encargo": (696, 737),
             "derivada": (439.5, 760), "otra": (96, 779)}
    if d.get("clase_obra"): mark(c, *clase[d["clase_obra"]])
    for i, a in enumerate(d.get("autores", [])[:4]):
        y = 863 + 17.5 * i
        put(c, 30, y, a.get("nombre", ""))
        if a.get("nivel"): put(c, 496.5, y, a["nivel"], center=True)
        cod = a.get("codigo") or ""
        if len(cod) > 7:   # códigos nuevos (10 dígitos) no caben en las 7 casillas: se unen las casillas de la fila
            c.setFillColorRGB(1, 1, 1); c.rect(px(541), H - px(y + 4), px(195), px(15), stroke=0, fill=1)
            c.setFillColorRGB(0, 0, 0); put(c, 638.5, y, cod, center=True)
        else:
            cells(c, cod, 539, 28.43, y, 7)
    ext = d.get("colaboracion_externa")
    if ext is True: mark(c, 239.5, 982)
    elif ext is False: mark(c, 410.5, 982)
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
