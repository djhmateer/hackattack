# Hack Attack

Planning and printables for **Hack Attack**, this year's theme for a lunchtime Coding Club for 8–11 year olds. The children are White Hat hackers taking on Missions against a Black Hat outlaw, Rattlesnake Rex. The club runs on Wednesdays from January to July, with three Leaders who come when they can.

The words used here (Mission, Session, Leaders' Log, Rank…) are defined, with examples, in [GLOSSARY.md](GLOSSARY.md).

## Where we are (13 Dec 2026)

**Decided**
- Two Terms. Spring term is Codes & Ciphers. In the summer term, Build, children make White Hat gadgets.
- A normal Session: children arrive in dribs and drabs, pair up, and pick Mission cards from the Mission board. It ends with a Debrief: Rank-ups, then Rex's trick of the week. Any one Leader can run it alone. See [docs/session.md](docs/session.md).
- Three Boss Missions on the Big Screen: Recruitment in Session 1, and one at the end of each Term.
- Progress is kept on paper. The Leaders' Log holds real names and ticks. The Wall chart shows Codenames and Ranks only.
- Ranks: Deputy at 3 Missions, Sheriff at 8, Marshal at 15 plus a hard Mission from each Term. See [docs/adr/0001-rank-rule.md](docs/adr/0001-rank-rule.md).
- The school wifi test has been run (see `old/nettest/`).

**Ready to print**
- Mission cards: 10 Basic Training and 15 Codes & Ciphers.
- The Codename list.
- The Hacker's Code, to sign.
- The Rattlesnake Rex Wanted poster.

**Still to do**
- [ ] Record the wifi test result (SSE, websockets or neither) as an ADR. It decides how the Boss Missions get built.
- [ ] Build the Recruitment Boss Mission for real (the game flow is in `prototype/recruitment-flow.html`).
- [ ] Rex's trick of the week: about 10 for the spring term.
- [ ] A printable Leaders' Log and Wall chart.
- [ ] The spring term Boss Mission.
- [ ] Mission cards for the summer term (Build), and its Boss Mission.
- [ ] Decide where the box of cards and the Leaders' Log is kept at school.

## What's where

| Path | What it is |
|---|---|
| `GLOSSARY.md` | Every term we use, with an example |
| `docs/session.md` | How to run a Session and a Boss Mission week; the Mission card format |
| `docs/codenames.md` | The fixed Codename list and its rules |
| `docs/hackers-code.md` | The Hacker's Code, with notes for Leaders |
| `docs/hackers-code.html` | The Hacker's Code as an A4 sheet to sign |
| `docs/wanted-poster.html` | The Rattlesnake Rex Wanted poster (A3) |
| `docs/adr/` | Decisions that need their reasons written down |
| `missions/*.md` | The Mission cards, with answers for Leaders at the bottom |
| `missions/print_cards.py` | Turns the Mission card files into `missions/cards.html` |
| `prototype/recruitment-flow.html` | Throwaway prototype of the Recruitment game flow |
| `old/` | Superseded material: first thoughts, the year-structure prototype, the wifi test and its server scripts |

## Setup

You need git and a browser (Chrome or Edge). You only need [uv](https://docs.astral.sh/uv/) to rebuild the Mission cards.

```bash
git clone https://github.com/djhmateer/hackattack.git
cd hackattack
```

## Printing

Open each page in Chrome or Edge and print with scale 100%.

| What | How | Paper |
|---|---|---|
| Mission cards | `uv run missions/print_cards.py`, then open `missions/cards.html` | A4, four cards a page. Print in colour: the border shows the tier |
| Hacker's Code | Open `docs/hackers-code.html` | A4, one per child plus spares |
| Wanted poster | Open `docs/wanted-poster.html` | A3, or A4 with "Fit to page". Turn on "Background graphics" for the parchment colour |
| Codename list | Print `docs/codenames.md` from GitHub | A4, one for the box |

To change a Mission card, edit `missions/basic-training.md` or `missions/codes-and-ciphers.md`, rerun the print script, and reprint. If the Hacker's Code wording changes, change both `docs/hackers-code.md` and `docs/hackers-code.html`.

## Keep out of this repo

This repo is public. Never put children's real names, the school's name, class names, Leaders' names or photos of the room here. Codenames only.
