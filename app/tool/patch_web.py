"""`flutter create --platforms=web` жасаған web/ папкасын мектепке бейімдеу (атауы, түстері, белгішелері)."""
import json
import re
import shutil
import sys
from pathlib import Path

app = Path(__file__).resolve().parent.parent
web, assets = app / "web", app / "web_assets"

for name in ["Icon-192.png", "Icon-512.png", "Icon-maskable-192.png", "Icon-maskable-512.png"]:
    shutil.copy(assets / name, web / "icons" / name)
shutil.copy(assets / "favicon.png", web / "favicon.png")

m = json.loads((web / "manifest.json").read_text(encoding="utf-8"))
m.update({
    "name": "Б.Соқпақбаев атындағы №53 орта мектеп",
    "short_name": "№53 мектеп",
    "description": "Қоңырау кестесі, сабақ кестесі, хабарландырулар, мерекелер",
    "start_url": ".",
    "display": "standalone",
    "background_color": "#F3F6F9",
    "theme_color": "#0A6E9E",
    "lang": "kk",
})
(web / "manifest.json").write_text(json.dumps(m, ensure_ascii=False, indent=2), encoding="utf-8")

html = (web / "index.html").read_text(encoding="utf-8")
html, n = re.subn(r"<title>.*?</title>", "<title>№53 мектеп</title>", html, count=1, flags=re.S)
if n != 1:
    sys.exit("patch_web: <title> табылмады")
html = re.sub(r"<html[^>]*>", '<html lang="kk">', html, count=1)
html = re.sub(r'(<meta name="apple-mobile-web-app-title" content=")[^"]*(")', r"\1№53 мектеп\2", html)
html = re.sub(r'(<meta name="description" content=")[^"]*(")', r"\1№53 мектеп: қоңырау кестесі, сабақ кестесі, хабарландырулар\2", html)
if 'name="theme-color"' not in html:
    html = html.replace("</head>", '  <meta name="theme-color" content="#0A6E9E">\n</head>', 1)
html = html.replace("<body>", '<body style="background:#F3F6F9">', 1)
(web / "index.html").write_text(html, encoding="utf-8")
print("patch_web: дайын")
