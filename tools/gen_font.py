"""Sinh font riêng của Lilchef: "Lilchef Chunky" - pixel, nét dọc dày 2px, nét ngang 1px, góc bo.

Chạy:  python tools/gen_font.py   (cần: pip install fonttools)
Kết quả: assets/fonts/LilchefChunky.ttf  (font vector dựng từ ô pixel -> có viền chữ, co giãn được)
1 pixel = 100 đơn vị, 1 em = 10 pixel. Chữ nét nhất khi cỡ chữ là bội số của 10.
Mỗi glyph: các hàng cách nhau bằng dấu cách, '#' = pixel, '_' = hàng trống.
Hàng 0..6 nằm trên đường chân chữ (chữ hoa cao 7), hàng 7..8 là phần đuôi (g, j, p, q, y).
"""
import os
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen

ROOT = os.path.join(os.path.dirname(__file__), "..")
OUT = os.path.join(ROOT, "assets", "fonts")
os.makedirs(OUT, exist_ok=True)
P = 100

G = {
    "A": ".####. ##..## ##..## ###### ##..## ##..## ##..##",
    "B": "#####. ##..## ##..## #####. ##..## ##..## #####.",
    "C": ".####. ##..## ##.... ##.... ##.... ##..## .####.",
    "D": "####.. ##.##. ##..## ##..## ##..## ##.##. ####..",
    "E": "###### ##.... ##.... #####. ##.... ##.... ######",
    "F": "###### ##.... ##.... #####. ##.... ##.... ##....",
    "G": ".####. ##..## ##.... ##.### ##..## ##..## .#####",
    "H": "##..## ##..## ##..## ###### ##..## ##..## ##..##",
    "I": "#### .##. .##. .##. .##. .##. ####",
    "J": "...### ....## ....## ....## ##..## ##..## .####.",
    "K": "##..## ##.##. ####.. ###... ####.. ##.##. ##..##",
    "L": "##.... ##.... ##.... ##.... ##.... ##.... ######",
    "M": "##...## ###.### ####### ##.#.## ##...## ##...## ##...##",
    "N": "##..## ###.## ###.## ##.### ##.### ##..## ##..##",
    "O": ".####. ##..## ##..## ##..## ##..## ##..## .####.",
    "P": "#####. ##..## ##..## #####. ##.... ##.... ##....",
    "Q": ".####. ##..## ##..## ##..## ##.#.# ##..#. .##.##",
    "R": "#####. ##..## ##..## #####. ####.. ##.##. ##..##",
    "S": ".####. ##..## ##.... .####. ....## ##..## .####.",
    "T": "###### ..##.. ..##.. ..##.. ..##.. ..##.. ..##..",
    "U": "##..## ##..## ##..## ##..## ##..## ##..## .####.",
    "V": "##..## ##..## ##..## ##..## ##..## .####. ..##..",
    "W": "##...## ##...## ##...## ##.#.## ####### ###.### ##...##",
    "X": "##..## ##..## .####. ..##.. .####. ##..## ##..##",
    "Y": "##..## ##..## ##..## .####. ..##.. ..##.. ..##..",
    "Z": "###### ....## ...##. ..##.. .##... ##.... ######",
    "a": "_ _ .####. ....## .##### ##..## .#####",
    "b": "##.... ##.... #####. ##..## ##..## ##..## #####.",
    "c": "_ _ .####. ##.... ##.... ##.... .####.",
    "d": "....## ....## .##### ##..## ##..## ##..## .#####",
    "e": "_ _ .####. ##..## ###### ##.... .####.",
    "f": "..###. .##... .##... ####.. .##... .##... .##...",
    "g": "_ _ .##### ##..## ##..## .##### ....## ##..## .####.",
    "h": "##.... ##.... #####. ##..## ##..## ##..## ##..##",
    "i": "## .. ## ## ## ## ##",
    "j": "..## .... ..## ..## ..## ..## ..## ..## ###.",
    "k": "##.... ##.... ##..## ##.##. ####.. ##.##. ##..##",
    "l": "##. ##. ##. ##. ##. ##. .##",
    "m": "_ _ ######. ##.#.## ##.#.## ##.#.## ##.#.##",
    "n": "_ _ #####. ##..## ##..## ##..## ##..##",
    "o": "_ _ .####. ##..## ##..## ##..## .####.",
    "p": "_ _ #####. ##..## ##..## ##..## #####. ##.... ##....",
    "q": "_ _ .##### ##..## ##..## ##..## .##### ....## ....##",
    "r": "_ _ ##.### ###... ##.... ##.... ##....",
    "s": "_ _ .##### ##.... .####. ....## #####.",
    "t": ".##... .##... ####.. .##... .##... .##... ..###.",
    "u": "_ _ ##..## ##..## ##..## ##..## .#####",
    "v": "_ _ ##..## ##..## ##..## .####. ..##..",
    "w": "_ _ ##.#.## ##.#.## ##.#.## ##.#.## .##.##.",
    "x": "_ _ ##..## .####. ..##.. .####. ##..##",
    "y": "_ _ ##..## ##..## ##..## ##..## .##### ....## .####.",
    "z": "_ _ ###### ...##. ..##.. .##... ######",
    "0": ".####. ##..## ##.### ###### ###.## ##..## .####.",
    "1": ".##. ###. .##. .##. .##. .##. ####",
    "2": ".####. ##..## ....## ...##. ..##.. .##... ######",
    "3": ".####. ##..## ....## ..###. ....## ##..## .####.",
    "4": "...##. ..###. .####. ##.##. ###### ...##. ...##.",
    "5": "###### ##.... #####. ....## ....## ##..## .####.",
    "6": ".####. ##.... ##.... #####. ##..## ##..## .####.",
    "7": "###### ....## ...##. ..##.. ..##.. ..##.. ..##..",
    "8": ".####. ##..## ##..## .####. ##..## ##..## .####.",
    "9": ".####. ##..## ##..## .##### ....## ....## .####.",
    ".": "_ _ _ _ _ ## ##",
    ",": "_ _ _ _ _ ## ## #.",
    "!": "## ## ## ## ## .. ##",
    "?": ".####. ##..## ....## ...##. ..##.. ...... ..##..",
    ":": ".. ## ## .. ## ## ..",
    ";": ".. ## ## .. ## ## #.",
    "-": "_ _ _ #### _ _ _",
    "−": "_ _ _ #### _ _ _",
    "+": "_ ..##.. ..##.. ###### ..##.. ..##.. _",
    "=": "_ _ ##### _ ##### _ _",
    "/": "....## ...##. ...##. ..##.. .##... .##... ##....",
    "%": "##...# ##..## ...##. ..##.. .##... ##..## #...##",
    "(": ".## ##. ##. ##. ##. ##. .##",
    ")": "##. .## .## .## .## .## ##.",
    "[": "### ##. ##. ##. ##. ##. ###",
    "]": "### .## .## .## .## .## ###",
    "'": "## ## #.",
    "’": "## ## #.",
    "\"": "##.## ##.## #..#.",
    "&": ".###.. ##.##. .###.. ###.## ##.##. ##..#. .###.#",
    "*": "_ #.#.# .###. ##### .###. #.#.# _",
    "#": "_ .#.#. ##### .#.#. ##### .#.#. _",
    "<": "...## ..##. .##.. ##... .##.. ..##. ...##",
    ">": "##... .##.. ..##. ...## ..##. .##.. ##...",
    "_": "_ _ _ _ _ _ _ ######",
    "|": "## ## ## ## ## ## ## ##",
    "·": "_ _ _ ## ## _ _",
    "★": "...#... ..###.. ####### .#####. ..###.. .##.##. ##...##",
    "›": "_ ##.. .##. ..## .##. ##.. _",
    "→": "_ ....#.. ....##. ####### ....##. ....#.. _",
    "●": "_ .###. ##### ##### ##### .###. _",
    "○": "_ .###. #...# #...# #...# .###. _",
    "✦": "..#.. ..#.. .###. ##### .###. ..#.. ..#..",
    "∞": "_ _ .##.##. #..#..# .##.##. _ _",
    "×": "_ _ ##..## .####. ..##.. .####. ##..##",
}
SPACE_ADV = 4


def glyph_name(ch: str) -> str:
    return "uni%04X" % ord(ch)


def parse(rows_s: str) -> set:
    """Lưới glyph -> tập pixel (hàng, cột). Hàng 0 = đỉnh chữ hoa, 6 = chân chữ."""
    px = set()
    for r, row in enumerate(rows_s.split(" ")):
        if row == "_":
            continue
        for c, ch in enumerate(row):
            if ch == "#":
                px.add((r, c))
    return px


# ---------------------------------------------------------------- dấu (tiếng Việt + Pháp)
# Dấu trên: 2 hàng, đặt cách thân chữ 1 hàng; dấu thứ hai (thanh trên mũ/trăng) chồng lên trên.
MARK_ABOVE = {
    "\u0301": ".## ##.",        # sắc
    "\u0300": "##. .##",        # huyền
    "\u0309": "### .#.",        # hỏi
    "\u0303": ".##.# #.##.",    # ngã
    "\u0302": ".##. #..#",      # mũ (â ê ô)
    "\u0306": "#..# .##.",      # trăng (ă)
    "\u0308": "#.# _",          # hai chấm (ë ü)
}
MARK_BELOW = {"\u0323": "##", "\u0327": ".# ##"}  # nặng, cedilla
# Chữ đ / Đ vẽ riêng
EXTRA = {
    "\u0111": "...### ..#### .##### ##..## ##..## ##..## .#####",
    "\u0110": ".####.. .##.##. .##..## ####.## .##..## .##.##. .####..",
    "\u0131": "_ _ ## ## ## ## ##",  # i không chấm (để gắn dấu)
}


def _mark(rows_s: str) -> set:
    return parse(rows_s)


def compose(ch: str):
    """Ghép chữ có dấu từ chữ gốc + dấu (NFD). Trả về tập pixel hoặc None nếu không ghép được."""
    import unicodedata
    if ch in EXTRA:
        return parse(EXTRA[ch])
    d = unicodedata.normalize("NFD", ch)
    base, marks = d[0], d[1:]
    if base == "i" and marks:
        base = "\u0131"
    src = EXTRA.get(base) or G.get(base)
    if src is None or not marks:
        return None
    px = set(parse(src))
    cols = [c for _, c in px]
    left, right = min(cols), max(cols)
    width = right - left + 1
    top = min(r for r, _ in px)
    # móc (ơ ư): 2 pixel ở góc trên bên phải
    if "\u031b" in marks:
        for r in (top - 1, top):
            px.add((r, right + 1))
        marks = marks.replace("\u031b", "")
    level = top - 1  # hàng trống ngay trên thân chữ
    for m in marks:
        if m in MARK_ABOVE:
            mp = _mark(MARK_ABOVE[m])
            mh = max(r for r, _ in mp) + 1
            mw = max(c for _, c in mp) + 1
            off = left + (width - mw + 1) // 2
            base_r = level - mh
            for r, c in mp:
                px.add((base_r + r, off + c))
            level = base_r
        elif m in MARK_BELOW:
            mp = _mark(MARK_BELOW[m])
            mw = max(c for _, c in mp) + 1
            off = left + (width - mw + 1) // 2
            below = max(r for r, _ in px if True) + 1 if base in "gjpqy" else 7
            below = max(below, 7)
            for r, c in mp:
                px.add((below + r, off + c))
        else:
            return None
    return px


def accented_chars():
    """Mọi chữ tiếng Việt có dấu + vài chữ Pháp hay gặp trong tên món (FLAMBÉ, CRÊPE, BRÛLÉE)."""
    import unicodedata
    out = []
    vowels = "aăâeêioôơuưy"
    tones = ["", "\u0300", "\u0301", "\u0309", "\u0303", "\u0323"]
    for v in vowels + vowels.upper():
        for t in tones:
            c = unicodedata.normalize("NFC", v + t)
            if len(c) == 1 and ord(c) > 127:
                out.append(c)
    out += list("\u0111\u0110" + "éèêëàâäçîïôöûùüÉÈÊËÀÂÄÇÎÏÔÖÛÙÜ")
    seen = []
    for c in out:
        if c not in seen and c not in G:
            seen.append(c)
    return seen


def draw(rows_s):
    px = parse(rows_s) if isinstance(rows_s, str) else rows_s
    left = min(c for _, c in px)
    right = max(c for _, c in px)
    width = right - left + 1  # bỏ cột trống hai bên, khoảng cách chữ luôn 1px
    pen = TTGlyphPen(None)
    for r in sorted({r for r, _ in px}):
        row_cols = sorted(c - left for rr, c in px if rr == r)
        i = 0
        while i < len(row_cols):
            st = row_cols[i]
            en = st
            while i + 1 < len(row_cols) and row_cols[i + 1] == en + 1:
                i += 1
                en = row_cols[i]
            i += 1
            y0 = (6 - r) * P
            x0, x1 = st * P, (en + 1) * P
            pen.moveTo((x0, y0))
            pen.lineTo((x0, y0 + P))
            pen.lineTo((x1, y0 + P))
            pen.lineTo((x1, y0))
            pen.closePath()
    return pen.glyph(), (width + 1) * P


for _ch in accented_chars():
    _px = compose(_ch)
    if _px:
        G[_ch] = _px


order = [".notdef", "space"] + [glyph_name(c) for c in G]
cmap = {32: "space"}
glyphs = {}
metrics = {}
empty = TTGlyphPen(None).glyph()
glyphs[".notdef"] = empty
metrics[".notdef"] = (SPACE_ADV * P, 0)
glyphs["space"] = empty
metrics["space"] = (SPACE_ADV * P, 0)
for ch, rows in G.items():
    n = glyph_name(ch)
    g, adv = draw(rows)
    glyphs[n] = g
    metrics[n] = (adv, 0)
    cmap[ord(ch)] = n

fb = FontBuilder(1000, isTTF=True)
fb.setupGlyphOrder(order)
fb.setupCharacterMap(cmap)
fb.setupGlyf(glyphs)
fb.setupHorizontalMetrics(metrics)
fb.setupHorizontalHeader(ascent=800, descent=-250)
fb.setupNameTable({"familyName": "Lilchef Chunky", "styleName": "Regular"})
fb.setupOS2(sTypoAscender=800, sTypoDescender=-250, sTypoLineGap=100, usWinAscent=800, usWinDescent=250)
fb.setupPost()
fb.save(os.path.join(OUT, "LilchefChunky.ttf"))
print("ok", len(G), "glyphs")
