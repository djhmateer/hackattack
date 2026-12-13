# /// script
# requires-python = ">=3.12"
# dependencies = []
# ///
"""Turn the Mission card files in this folder into cards.html: four cards per A4 page, ready to print.

Run from anywhere:  uv run missions/print_cards.py
Then open missions/cards.html in a browser and print it (A4, no margins scaling).
"""

import html
import re
from pathlib import Path

HERE = Path(__file__).parent
SOURCES = ["basic-training.md", "codes-and-ciphers.md"]
TIERS = {"Easy": "easy", "Medium": "medium", "Hard": "hard"}


def inline(text):
    """Escape HTML, then turn `code`, **bold** and *italic* into tags."""
    text = html.escape(text, quote=False)
    text = re.sub(r"`([^`]+)`", r"<code>\1</code>", text)
    text = re.sub(r"\*\*([^*]+)\*\*", r"<b>\1</b>", text)
    text = re.sub(r"\*([^*]+)\*", r"<em>\1</em>", text)
    return text


def read_cards(path):
    """Read one Missions file. A card starts with a **ID Title** line; 'For Leaders' ends the cards."""
    cards = []
    tier = "training" if path.name.startswith("basic") else ""
    card = None
    for line in path.read_text(encoding="utf-8").splitlines():
        if line.startswith("## "):
            heading = line[3:].strip()
            if heading.startswith("For Leaders"):
                break
            tier = TIERS.get(heading, tier)
        elif line.startswith("**") and line.endswith("**"):
            card_id, title = line.strip("*").split(" ", 1)
            card = {"id": card_id, "title": title, "tier": tier, "note": "", "steps": [], "proof": ""}
            cards.append(card)
        elif card is None:
            continue
        elif line.startswith("Rex's note:"):
            card["note"] = line.removeprefix("Rex's note:").strip().strip("*")
        elif line.startswith("- "):
            card["steps"].append(line[2:].strip())
        elif line.startswith("  ") and line.strip() and card["steps"]:
            card["steps"][-1] += " " + line.strip()
        elif line.startswith("Proof:"):
            card["proof"] = line.removeprefix("Proof:").strip()
    return cards


def card_html(card):
    label = {"training": "Basic Training", "easy": "Easy", "medium": "Medium", "hard": "Hard"}[card["tier"]]
    steps = "".join(f"<li>{inline(s)}</li>" for s in card["steps"])
    return f"""
<div class="card {card['tier']}">
  <div class="top"><span>HACK ATTACK</span><span class="tier">{label}</span></div>
  <h2><span class="id">{card['id']}</span> {inline(card['title'])}</h2>
  <div class="note"><b>Rattlesnake Rex:</b> {inline(card['note'])}</div>
  <ol>{steps}</ol>
  <div class="proof"><b>Show a Leader:</b> {inline(card['proof'])}</div>
</div>"""


PAGE = """<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<title>Hack Attack Mission cards</title>
<style>
  @page { size: A4; margin: 8mm; }
  * { box-sizing: border-box; }
  body { margin: 0; font-family: "Comic Sans MS", "Chalkboard SE", Arial, sans-serif; background: #ddd; }
  .sheet { width: 194mm; height: 281mm; margin: 8mm auto; display: grid;
           grid-template-columns: 1fr 1fr; grid-template-rows: 1fr 1fr; gap: 4mm;
           page-break-after: always; background: white; }
  .card { border: 1.2mm solid var(--c); border-radius: 5mm; padding: 5mm; display: flex; flex-direction: column;
          gap: 3mm; overflow: hidden; font-size: 12.5pt; line-height: 1.3; }
  .training { --c: #1f6feb; } .easy { --c: #2da44e; } .medium { --c: #d4a72c; } .hard { --c: #cf222e; }
  .top { display: flex; justify-content: space-between; font-size: 9pt; letter-spacing: 1px; font-weight: bold; }
  .tier { background: var(--c); color: white; padding: 0.5mm 3mm; border-radius: 3mm; }
  h2 { margin: 0; font-size: 17pt; line-height: 1.15; }
  .id { font-size: 10pt; color: #555; display: block; }
  .note { background: #f6f1e7; border-left: 2mm solid #333; padding: 2mm 3mm; font-size: 11.5pt; }
  ol { margin: 0; padding-left: 6mm; flex: 1; }
  li { margin-bottom: 2mm; }
  code { font-family: "Courier New", monospace; font-weight: bold; font-size: 0.95em; word-break: break-word; }
  .proof { border: 0.6mm dashed var(--c); border-radius: 3mm; padding: 2mm 3mm; font-size: 11.5pt; }
  @media print { body { background: none; } .sheet { margin: 0; } }
</style>
</head>
<body>
{sheets}
</body>
</html>
"""


def main():
    cards = [c for name in SOURCES for c in read_cards(HERE / name)]
    sheets = []
    for i in range(0, len(cards), 4):
        sheets.append('<div class="sheet">' + "".join(card_html(c) for c in cards[i:i + 4]) + "</div>")
    out = HERE / "cards.html"
    out.write_text(PAGE.replace("{sheets}", "\n".join(sheets)), encoding="utf-8")
    print(f"Wrote {len(cards)} cards on {len(sheets)} pages to {out}")


if __name__ == "__main__":
    main()
