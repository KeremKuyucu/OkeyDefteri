"""Play Store görsellerini üretir.

    python tool/store/build_images.py                     # tr ve en
    python tool/store/build_images.py --langs tr          # tek dil
    python tool/store/build_images.py --no-capture        # ekranları yeniden çekme
    python tool/store/build_images.py clean a.png b.png   # telefon ekran
                                                          # görüntüsünü temizle
    python tool/store/build_images.py screenshots         # store/screenshots'ı
                                                          # yenile (README)
    python tool/store/build_images.py site                # web sitesi için
                                                          # 1920x1080 tanıtım resmi

Akış: capture_test.dart uygulamanın gerçek ekranlarını çeker, bu betik onları
8 parçalık tek bir panoramaya yerleştirir ve 1080x1920 parçalara keser. Böylece
renkler ve nesneler bir görselden diğerine kesintisiz akar.

Yazılar captions.json içinde. Çıktı: store/images/<dil>/1.png ... 8.png ve
feature_graphic.png (1024x500). Gerekenler: Chrome veya Edge, Pillow, Flutter.
"""
import argparse
import html
import json
import os
import shutil
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
SHOTS = ROOT / "build/store/shots"
OUT = ROOT / "store/images"
CAPTIONS = json.loads((Path(__file__).parent / "captions.json").read_text("utf8"))
W, H, N = 1080, 1920, 8
SHOT_W, SHOT_H = 1200, 2580


def save(im, path):
    """Görüntü aynıysa dosyaya dokunmaz; git ve Play gereksiz değişiklik görmez."""
    im = im.convert("RGB")
    if path.exists():
        with Image.open(path) as old:
            if old.size == im.size and old.convert("RGB").tobytes() == im.tobytes():
                return
    im.save(path)


# ---------------------------------------------------------------- temizleme
def clean(paths, top, bottom):
    """Durum çubuğunu ve alttaki gezinme çubuğunu keser; aslına dokunmaz."""
    for p in map(Path, paths):
        im = Image.open(p).convert("RGB")
        w, h = im.size
        cut_top = round(h * 0.0567) if top is None else top
        cut_bottom = bottom
        if cut_bottom is None:
            # Gezinme çubuğu: kenar pikselleri alttan yukarı aynı kalan şerit.
            edge, cut_bottom = im.getpixel((2, h - 1)), 0
            while cut_bottom < h * 0.08 and im.getpixel((2, h - 1 - cut_bottom)) == edge:
                cut_bottom += 1
            if cut_bottom >= h * 0.08:  # çubuk değil, düz arka plan
                cut_bottom = 0
        out = p.with_name(p.stem + "_clean.png")
        im.crop((0, cut_top, w, h - cut_bottom)).save(out)
        print(f"{p.name}: üst {cut_top}px, alt {cut_bottom}px kesildi -> {out}")


# ---------------------------------------------------------------- yakalama
def capture(langs, groups=("table,palettes", "input", "records")):
    flutter = shutil.which("flutter")
    if not flutter:
        sys.exit("flutter bulunamadı (PATH).")
    env = dict(os.environ)

    def run(scenes):
        return scenes, subprocess.run(
            [flutter, "test", "--no-pub", "tool/store/capture_test.dart",
             f"--dart-define=LANGS={','.join(langs)}",
             f"--dart-define=SCENES={scenes}"],
            cwd=ROOT, env=env, capture_output=True, text=True,
            encoding="utf8", errors="replace")

    with ThreadPoolExecutor(3) as pool:
        for scenes, r in pool.map(run, groups):
            if r.returncode:
                print(r.stdout[-3000:], r.stderr[-1000:])
                sys.exit(f"Ekranlar çekilemedi: {scenes}")
            print("çekildi:", scenes)


# README'nin kullandığı dosyalar: çekilen ekran -> store/screenshots içindeki ad
SCREENSHOTS = {
    **{n: n for n in ("home", "new_game", "game", "score_history", "past_games", "career",
                      "game_rules", "settings")},
    "stats": "game_scoreboard",
}


def screenshots(lang):
    """store/screenshots içindeki düz ekran görüntülerini yeniler."""
    capture([lang], ("table", "records", "readme"))
    for shot, name in SCREENSHOTS.items():
        save(Image.open(SHOTS / lang / f"{shot}.png"), ROOT / f"store/screenshots/{name}.png")
        print("yenilendi:", name)


# ---------------------------------------------------------------- HTML yardımcıları
def uri(p):
    return Path(p).resolve().as_uri()


def css(**k):
    return ";".join(f"{a.replace('_', '-')}:{v}" for a, v in k.items())


class Shots:
    def __init__(self, lang):
        self.dir = SHOTS / lang
        self.rects = {}
        for f in self.dir.glob("rects_*.json"):
            self.rects.update(json.loads(f.read_text("utf8")))

    def phone(self, name, x, y, w, rot=0, clip=""):
        """Telefon çerçevesi içinde ekran. x, y: sol üst; w: dış genişlik."""
        b = w * 0.026
        h = (w - 2 * b) * SHOT_H / SHOT_W + 2 * b
        return (
            f'<div class="phone" style="left:{x}px;top:{y}px;width:{w}px;height:{h}px;'
            f'border-radius:{w * .135}px;transform:rotate({rot}deg);{clip}">'
            f'<div style="position:absolute;inset:{b}px;border-radius:{w * .112}px;'
            f'background:url({uri(self.dir / (name + ".png"))}) 0 0/100% 100%"></div>'
            f'<i style="left:50%;top:{b + w * .022}px;width:{w * .036}px;height:{w * .036}px;'
            f'margin-left:{-w * .018}px"></i></div>'
        )

    def cut(self, name, part, x, y, w, rot=0, i=0, radius=16, trim=0):
        """Ekrandaki tek bir parçayı kesip havada duran kart yapar."""
        rx, ry, rw, rh = self.rects[name][part][i]
        rh -= trim
        s = w / rw
        return (
            f'<div class="cut" style="left:{x}px;top:{y}px;width:{w}px;height:{rh * s}px;'
            f"border-radius:{radius * 3 * s}px;transform:rotate({rot}deg);"
            f"background:url({uri(self.dir / (name + '.png'))}) "
            f'{-rx * s}px {-ry * s}px/{SHOT_W * s}px {SHOT_H * s}px"></div>'
        )

    def height(self, name, part, w, i=0):
        _, _, rw, rh = self.rects[name][part][i]
        return rh * w / rw


def head(n, text, color="#FFF8E7", sub="", top=110, height=350, clip=""):
    s = f'<p style="color:{color}">{html.escape(sub)}</p>' if sub else ""
    return (f'<div class="head" data-h="{height}" style="left:{n * W + 70}px;top:{top}px;'
            f'{clip}"><h1 style="color:{color}">{html.escape(text)}</h1>{s}</div>')


# Okey taşları: k kırmızı, s sarı, m mavi, y siyah
INK = {"k": "#C62828", "s": "#E08600", "m": "#1565C0", "y": "#1B1B1B"}
TW, TH = 140, 206  # ıstakadaki taş


def tile(code, x, y, w=TW, rot=0):
    """Tek bir okey taşı; code örneği: 13k."""
    ink = INK[code[-1]]
    return (f'<div class="tile" style="left:{x}px;top:{y}px;width:{w}px;height:{w * TH / TW}px;'
            f'border-radius:{w * .13}px;transform:rotate({rot}deg);color:{ink}">'
            f'<b style="font-size:{w * .66}px;top:{w * .1}px;width:100%">{code[:-1]}</b>'
            f'<i style="left:{w * .36}px;top:{w * 1.03}px;width:{w * .28}px;height:{w * .28}px;'
            f'background:{ink}"></i></div>')


# Istaka bütün görseller boyunca uzanır. Her grup geçerli bir per ya da çifttir;
# 3. görselde hesap makinesinde toplanan taşlar, 5. görselde o turun hedefi
# (dörtlü küt) durur.
RACK = [
    (90, "10k 11k 12k 13k"), (780, "8s 8m 8y"), (1330, "1m 2m 3m 4m 5m"),
    (2262, "3k 4k 9y 7m 11s 12s"), (3270, "6k 6y 6m"), (3800, "9s 10s 11s 12s"),
    (4568, "9k 9s 9m 9y"), (5250, "2y 3y 4y"), (5860, "13k 13m 13y"),
    (6400, "5s 6s 7s 8s"), (7090, "1k 1s 1y"), (7640, "10y 11y 12y 13y"), (8310, "7k 7k"),
]


def rack(width, groups, top=1650, scale=1.0):
    step = (TW + 6) * scale
    tiles = "".join(tile(c, x + i * step, top, TW * scale)
                    for x, g in groups for i, c in enumerate(g.split()))
    back, lip = top + 60 * scale, top + 168 * scale
    return (f'<div class="wood back" style="left:0;top:{back}px;width:{width}px;height:{H}px"></div>{tiles}'
            f'<div class="wood" style="left:0;top:{lip}px;width:{width}px;height:{H}px"></div>')


def ground():
    """Uygulamanın dört renk paleti arasında yumuşakça geçen çuha."""
    stops = [("#1C5A2A", 0), ("#236B34", 14), ("#1C5A2A", 27), ("#0B5670", 40), ("#0C4A86", 51),
             ("#4B3A8C", 66), ("#7A2F52", 79), ("#8E3A28", 90), ("#7C2E1F", 100)]
    grad = ",".join(f"{c} {p}%" for c, p in stops)
    glow = "".join(f'<div style="left:{i * W - 260}px;top:250px;width:1600px;height:1600px;'
                   'background:radial-gradient(closest-side,rgba(255,255,255,.17),transparent)"></div>'
                   for i in range(N))
    # Uygulamanın mevcut tanıtım görselindeki şerit; görselden görsele akar.
    wave = "M-200 900" + "".join(
        f"C{i * W + 150} {250 if i % 2 else 1500} {i * W + 700} {250 if i % 2 else 1500} {(i + 1) * W} 900"
        for i in range(N + 1))
    return (f'<div style="left:0;top:0;width:{W * N}px;height:{H}px;background:linear-gradient(90deg,{grad})">'
            f'</div>{glow}<svg style="left:0;top:0" width="{W * N}" height="{H}">'
            f'<path d="{wave}" fill="none" stroke="#fff" stroke-opacity=".07" stroke-width="210"/></svg>')


STYLE = """
@font-face{font-family:R;font-weight:900;src:url(%(black)s)}
@font-face{font-family:R;font-weight:500;src:url(%(medium)s)}
*{margin:0;box-sizing:border-box}
html,body{overflow:hidden;background:#1C5A2A}
body{position:relative;font-family:R}
body *{position:absolute}
.head{width:940px;text-align:center}
.head>*{position:static}
h1{font-weight:900;font-size:112px;line-height:1.04;letter-spacing:-.022em;text-wrap:balance}
p{font-weight:500;font-size:44px;margin-top:26px;opacity:.86;text-wrap:balance}
.phone{background:#0B0B10;box-shadow:0 0 0 3px #3b3b46,0 50px 90px rgba(0,0,0,.42)}
.phone i{background:#0B0B10;border-radius:50%%}
.cut{box-shadow:0 28px 60px rgba(0,0,0,.38)}
.tile{background:linear-gradient(135deg,#FFFCF2,#EADFC4);text-align:center;
box-shadow:inset 0 2px 1px #fff,inset -4px -5px 7px rgba(120,90,40,.28),5px 8px 14px rgba(0,0,0,.38)}
.tile b{left:0;font-weight:900;line-height:1;letter-spacing:-.05em}
.tile i{border-radius:50%%;box-shadow:inset 2px 3px 4px rgba(0,0,0,.3)}
.wood{background:linear-gradient(#9C6438,#6E411F 60px,#4A2912 130px);
box-shadow:inset 0 4px 2px rgba(255,220,170,.35),0 -8px 16px rgba(0,0,0,.28)}
.wood.back{background:#4A2912;box-shadow:0 -14px 30px rgba(0,0,0,.3)}
.pill{background:rgba(255,255,255,.2);color:#fff;font-weight:500;font-size:22px;letter-spacing:.04em;
padding:9px 20px;border-radius:99px}
"""
FIT = """<script>document.fonts.ready.then(()=>{for(const b of document.querySelectorAll('.head')){
const h=b.querySelector('h1');let s=parseFloat(getComputedStyle(h).fontSize);
while(s>50&&(b.offsetHeight>+b.dataset.h||h.scrollWidth>h.clientWidth))h.style.fontSize=(s-=2)+'px'}})</script>"""


def panorama(lang):
    t, s = CAPTIONS[lang], Shots(lang)
    logo = uri(ROOT / "store/icons/logo_adaptive_foreground.png")
    p = [ground()]

    # 1: açılış
    p.append(head(0, t["hero"], sub=t["hero_sub"], top=110, height=430))
    p.append(f'<img src="{logo}" style="left:390px;top:430px;width:900px;transform:rotate(9deg);'
             'filter:drop-shadow(0 40px 50px rgba(0,0,0,.35))">')
    p.append(s.phone("game", 90, 640, 650, -6))

    # 2: tur sonu; üstte takım skoru
    x = W
    p.append(head(1, t["round_end"]))
    p.append(s.phone("round_end", x + 195, 530, 690, 3))

    # 3: hesap makinesi; toplanan taşlar ıstakada
    x = 2 * W
    p.append(head(2, t["calculator"]))
    p.append(s.cut("calculator", "sheet", x + 180, 520, 720, 0, radius=28))

    # 4: kamera
    x = 3 * W
    p.append(head(3, t["scanner"]))
    p.append(s.phone("scanner", x + 195, 530, 690))

    # 5: Americano; turun kuralı büyütülmüş
    x = 4 * W
    p.append(head(4, t["americano"]))
    p.append(s.phone("americano", x + 195, 530, 690, -3))
    p.append(s.cut("americano", "round", x + 70, 670, 940, -3))

    # 6: puan grafiği
    x = 5 * W
    p.append(head(5, t["stats"]))
    p.append(s.phone("stats", x + 195, 530, 690, 3))
    p.append(s.cut("stats", "chart", x + 60, 1010, 960, -2, radius=20))

    # 7: oyuncu karneleri
    x = 6 * W
    p.append(head(6, t["career"]))
    p.append(s.phone("career", x + 195, 530, 690, -3))

    # 8: dört palet, eldeki taşlar gibi yelpaze
    x = 7 * W
    p.append(head(7, t["palettes"], sub=t["palettes_sub"], height=380))
    for name, dx, y, rot in (("feltGreen_light", 15, 730, -14), ("lavender_dark", 190, 640, -5),
                             ("oceanBlue_light", 400, 640, 5), ("terracotta_dark", 590, 740, 14)):
        p.append(s.phone(f"game_{name}", x + dx, y, 470, rot))
    p.append(rack(W * N, RACK))
    return "".join(p)


def feature(lang):
    """Tanıtım görseli. Türkçe için hazır tasarım (BANNERS) kullanılır."""
    t, s = CAPTIONS[lang], Shots(lang)
    logo = uri(ROOT / "store/icons/logo_adaptive_foreground.png")
    return ('<div style="left:0;top:0;width:1024px;height:500px;'
            'background:radial-gradient(circle at 70% 35%,#2F7D40,#143F1E 78%)"></div>'
            '<svg style="left:0;top:0" width="1024" height="500"><path d="M380 -80C700 120 300 330 560 580" '
            'fill="none" stroke="#fff" stroke-opacity=".08" stroke-width="110"/></svg>'
            f'<img src="{logo}" style="left:610px;top:-20px;width:400px;transform:rotate(6deg);'
            'filter:drop-shadow(0 20px 26px rgba(0,0,0,.35))">'
            '<div class="head" data-h="180" style="left:64px;top:92px;width:520px;text-align:left">'
            f'<h1 style="font-size:88px;color:#fff">{html.escape(t["name"])}</h1></div>'
            '<div class="pill" style="left:64px;top:296px">101 • OKEY • AMERICANO</div>'
            + rack(1024, [(64, "10k 11k 12k 13k"), (416, "8s 8m 8y"), (690, "1m 2m 3m 4m")], top=384, scale=.55))


def site(lang):
    """Yatay tanıtım resmi. Site kenarları kırptığı için içerik x=180-1700 arasındadır."""
    s = Shots(lang)
    logo = uri(ROOT / "store/icons/logo_adaptive_foreground.png")
    return (
        '<div style="left:0;top:0;width:1920px;height:1080px;'
        'background:radial-gradient(circle at 28% 42%,#2F7D40,#123A1B 80%)"></div>'
        '<svg style="left:0;top:0" width="1920" height="1080"><path d="M620 -120C1180 260 560 760 1060 1200" '
        'fill="none" stroke="#fff" stroke-opacity=".06" stroke-width="200"/></svg>'
        f'<img src="{logo}" style="left:110px;top:60px;width:680px;transform:rotate(6deg);'
        'filter:drop-shadow(0 34px 44px rgba(0,0,0,.35))">'
        '<div class="head" data-h="110" style="left:160px;top:770px;width:580px">'
        '<h1 style="color:#FFF8E7;font-size:84px;white-space:nowrap">Okey Defteri</h1></div>'
        + s.phone("scanner", 1270, 250, 370, 9) + s.phone("home", 750, 250, 370, -9)
        + s.phone("game", 990, 90, 415))


# Elde hazır bir tanıtım görseli varsa yeniden çizilmez, olduğu gibi kullanılır.
BANNERS = {"tr": ROOT / "store/feature_graphic_1024x500.png"}


# ---------------------------------------------------------------- çizim
def browser():
    for c in (os.environ.get("CHROME"), shutil.which("chrome"), shutil.which("google-chrome"),
              r"C:\Program Files\Google\Chrome\Application\chrome.exe",
              r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe",
              "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"):
        if c and Path(c).exists():
            return c
    sys.exit("Chrome veya Edge bulunamadı; CHROME ortam değişkeniyle yolunu verin.")


def render(body, w, h, out):
    fonts = Path(shutil.which("flutter")).resolve().parent / "cache/artifacts/material_fonts"
    style = STYLE % {"black": uri(fonts / "roboto-black.ttf"), "medium": uri(fonts / "roboto-medium.ttf")}
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as tmp:
        page = Path(tmp) / "page.html"
        page.write_text(f'<!doctype html><meta charset="utf8"><style>{style}</style>'
                        f'<body style="width:{w}px;height:{h}px">{body}{FIT}', "utf8")
        subprocess.run([browser(), "--headless=new", "--hide-scrollbars", "--allow-file-access-from-files",
                        "--force-device-scale-factor=1", f"--window-size={w},{h}",
                        "--virtual-time-budget=8000", f"--user-data-dir={tmp}/profile",
                        f"--screenshot={out}", page.as_uri()],
                       check=True, capture_output=True, timeout=120)


def build(lang):
    out = OUT / lang
    out.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        pano, feat = Path(tmp) / "pano.png", Path(tmp) / "feature.png"
        render(panorama(lang), W * N, H, pano)
        if lang not in BANNERS:
            render(feature(lang), 1024, 500, feat)
        # Play Store saydamlık kabul etmediği için RGB kaydedilir.
        im = Image.open(pano).convert("RGB")
        assert im.size == (W * N, H), im.size
        for i in range(N):
            save(im.crop((i * W, 0, (i + 1) * W, H)), out / f"{i + 1}.png")
        if lang in BANNERS:
            shutil.copyfile(BANNERS[lang], out / "feature_graphic.png")
        else:
            save(Image.open(feat), out / "feature_graphic.png")
    return lang


def main():
    if sys.argv[1:2] == ["clean"]:
        a = argparse.ArgumentParser(prog="build_images.py clean")
        a.add_argument("files", nargs="+")
        a.add_argument("--top", type=int, help="üstten kesilecek piksel")
        a.add_argument("--bottom", type=int, help="alttan kesilecek piksel")
        o = a.parse_args(sys.argv[2:])
        return clean(o.files, o.top, o.bottom)
    if sys.argv[1:2] == ["screenshots"]:
        return screenshots(sys.argv[2] if len(sys.argv) > 2 else "en")
    if sys.argv[1:2] == ["site"]:
        a = argparse.ArgumentParser(prog="build_images.py site")
        a.add_argument("--no-capture", action="store_true")
        if not a.parse_args(sys.argv[2:]).no_capture:
            capture(["en"])
        out = ROOT / "build/store/site.png"
        render(site("en"), 1920, 1080, out)
        save(Image.open(out), out)
        return print("hazır:", out)
    a = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    a.add_argument("--langs", default=",".join(CAPTIONS))
    a.add_argument("--no-capture", action="store_true")
    o = a.parse_args()
    langs = o.langs.split(",")
    if missing := [x for x in langs if x not in CAPTIONS]:
        sys.exit(f"captions.json içinde yok: {', '.join(missing)}")
    if not o.no_capture:
        capture(langs)
    with ThreadPoolExecutor(3) as pool:
        for lang in pool.map(build, langs):
            print("hazır:", OUT / lang)


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf8")
    main()
