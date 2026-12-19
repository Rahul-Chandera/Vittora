#!/usr/bin/env python3
"""1.9.1 ASO galleries: six slots per market, framed with make_marketing.py's
layout (same ground, device frame and CoreText headlines).

Separate from make_marketing.py because the markets differ in more than language:
the India English set is rupee-only and leads with the payment list, while the
default English table says "dollar" (Assign Money) and must never reach an India
page. Each market names its own raw set, so a US capture cannot end up under a
rupee headline or the other way round.

Raw captures: $STORE_ROOT/raw/<set>   (capture_screenshots.sh)
Output:       $STORE_ROOT/final/<market>/<device>/NN-<slot>.png
              $STORE_ROOT/final/contact-sheet-<market>.png

  STORE_ROOT=/Volumes/Data/Projects/Vittora/Marketing/ASO-1.9.1 python3 Scripts/store/make_aso.py
"""
import os
import sys

from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_marketing as mm  # noqa: E402

STORE_ROOT = os.environ.get("STORE_ROOT") or sys.exit("set STORE_ROOT")
RAW = os.path.join(STORE_ROOT, "raw")
FINAL = os.path.join(STORE_ROOT, "final")

# Six slots per market, in upload order: (raw capture name, headline, supporting line).
# Headlines are the brief's; supporting lines stay short enough to read at phone width.
# No offers, prices, bank names or bank coverage claims.
US = [
    ("01-dashboard",    "Track spending\nwithout a bank login", "Add or import transactions yourself"),
    ("import",          "Start with\na statement",              "Preview every row before it's saved"),
    ("03-budgets",      "See what's left\nto spend",            "Category budgets that keep up as you spend"),
    ("assignmoney",     "Plan your\nnext paycheck",             "Spread your income across categories"),
    ("04-household",    "Share a\nhousehold budget",            "Invite family through iCloud"),
    ("10-yearinreview", "See your year\nin spending",           "Top categories and your biggest month"),
]
# Shared en-GB (India and other countries): no rupee or dollar wording, and the
# alternate first two lines from the brief.
GB = [
    ("01-dashboard",    "Track spending\nwithout a bank login", "Add or import transactions yourself"),
    ("import",          "Preview before\nyou import",           "Check every row before it's saved"),
    ("03-budgets",      "See what's left\nto spend",            "Category budgets that keep up as you spend"),
    ("assignmoney",     "Plan your\nnext payday",               "Spread your income across categories"),
    ("04-household",    "Share a\nhousehold budget",            "Invite family through iCloud"),
    ("10-yearinreview", "See your year\nin spending",           "Top categories and your biggest month"),
]
INDIA_EN = [
    ("02-transactions", "Where did your\nUPI money go?",        "Every payment, with readable payee names"),
    ("import",          "Review your\nUPI payments",            "Check each row before you import"),
    ("03-budgets",      "Plan the rest\nof the month",          "See what's left in every category"),
    ("assignmoney",     "Give every\nrupee a job",              "Spread this month's income across categories"),
    ("04-household",    "Share expenses\nat home",              "Invite family through iCloud"),
    ("10-yearinreview", "Look back at\nyour year",              "Top categories and your biggest month"),
]
HINDI = [
    ("02-transactions", "UPI से पैसे\nकहाँ खर्च हुए?",           "हर पेमेंट, पढ़ने में आसान नामों के साथ"),
    ("import",          "बैंक स्टेटमेंट से\nखर्च जाँचें",          "इम्पोर्ट से पहले हर पंक्ति देखें"),
    ("03-budgets",      "देखें कितना\nबजट बचा है",              "हर कैटेगरी में बची रकम"),
    ("assignmoney",     "हर रुपये का\nहिसाब रखें",              "इस महीने की आमदनी हर कैटेगरी में बाँटें"),
    ("04-household",    "घर का बजट\nसाथ बनाएँ",                "iCloud के ज़रिए परिवार को जोड़ें"),
    ("10-yearinreview", "साल भर का\nखर्च देखें",                "मुख्य कैटेगरी और सबसे बड़ा महीना"),
]

# market -> (captions, iPhone raw set, iPad raw set)
MARKETS = {
    "en-US":          (US,       "iphone-69",    "ipad-13"),
    "en-GB-shared":   (GB,       "iphone-69",    "ipad-13"),
    "cpp-india-en":   (INDIA_EN, "iphone-69-in", "ipad-13-in"),
    "cpp-india-hi":   (HINDI,    "iphone-69-hi", "ipad-13-hi"),
}

# Apple's accepted portrait/landscape sizes for each slot.
DEVICES = {
    "iphone-63": (1206, 2622),
    "iphone-69": (1320, 2868),
    "ipad-13":   (2752, 2064),
}

PALETTE_FOR = {"import": mm.PALETTE["02-transactions"]}


def slug(key):
    return key.split("-", 1)[1] if key[:2].isdigit() else key


def render_market(market, captions, phone_raw, pad_raw):
    made = []
    for device, (w, h) in DEVICES.items():
        raw_set = pad_raw if device == "ipad-13" else phone_raw
        outdir = os.path.join(FINAL, market, device)
        os.makedirs(outdir, exist_ok=True)
        for old in os.listdir(outdir):
            if old.endswith(".png"):
                os.remove(os.path.join(outdir, old))
        for index, (key, title, sub) in enumerate(captions):
            raw = os.path.join(RAW, raw_set, f"{key}.png")
            if not os.path.exists(raw):
                print(f"!! {market}/{device}: no raw capture {raw_set}/{key}.png")
                continue
            if device == "ipad-13":
                table = {key: (title.replace("\n", " "), sub)}
            else:
                table = {key: (title, sub)}
            if key in PALETTE_FOR:
                mm.PALETTE[key] = PALETTE_FOR[key]
            out = os.path.join(outdir, f"{index + 1:02d}-{slug(key)}.png")
            if device == "ipad-13":
                mm.compose_pad(raw, out, table, w, h)
            else:
                mm.compose_phone(raw, out, table, w, h)
            with Image.open(out) as check:
                assert check.size == (w, h) and check.mode == "RGB", (out, check.size, check.mode)
            made.append(out)
            print(market, device, os.path.basename(out))
    return made


def contact_sheet(market):
    """One row per device, six slots across, scaled to a common row height."""
    rows = []
    for device in DEVICES:
        files = sorted(f for f in os.listdir(os.path.join(FINAL, market, device)) if f.endswith(".png"))
        rows.append((device, [os.path.join(FINAL, market, device, f) for f in files]))
    row_h, pad, label_h = 640, 24, 56
    widths = []
    for _, files in rows:
        widths.append(sum(int(Image.open(f).width * row_h / Image.open(f).height) + pad for f in files) + pad)
    sheet = Image.new("RGB", (max(widths), len(rows) * (row_h + label_h + pad) + pad), (245, 246, 248))
    draw = ImageDraw.Draw(sheet)
    y = pad
    for device, files in rows:
        draw.text((pad, y + 12), f"{market} · {device}", fill=(17, 24, 39), font=mm.font(30))
        x = pad
        for f in files:
            im = Image.open(f)
            thumb = im.resize((int(im.width * row_h / im.height), row_h), Image.LANCZOS)
            sheet.paste(thumb, (x, y + label_h))
            x += thumb.width + pad
        y += row_h + label_h + pad
    path = os.path.join(FINAL, f"contact-sheet-{market}.png")
    sheet.save(path, "PNG")
    print("contact sheet", path)


def main():
    only = {m for m in os.environ.get("MARKETS", "").split(",") if m}
    specs = []
    for market, (captions, _, _) in MARKETS.items():
        for _, title, sub in captions:
            specs += [(line, "bold", mm.INK) for line in title.split("\n")]
            specs += [(title.replace("\n", " "), "bold", mm.INK), (sub, "medium", mm.MUTED)]
    mm.prerender_text(specs)
    for market, (captions, phone_raw, pad_raw) in MARKETS.items():
        if only and market not in only:
            continue
        if render_market(market, captions, phone_raw, pad_raw):
            contact_sheet(market)


if __name__ == "__main__":
    main()
