# Running a Session

How any one Leader runs Coding Club on a Wednesday lunchtime. Words in capitals are in `GLOSSARY.md`.

## What you need

- The Mission board: Basic Training cards, and the current Term's cards in three piles (easy, medium, hard). Earlier Terms' cards stay out too.
- The Leaders' Log and a pen.
- The Wall chart and Rank stickers.
- This week's Rex's trick of the week.
- Spare blank paper and pencils, for anything done unplugged.

## A normal Wednesday

**Before they arrive (5 min)**
Put out the Mission board. Put the Wall chart up next to the Wanted poster.

**As they arrive (dribs and drabs)**
- Each child finds a partner and a device. A child on their own joins a pair, or works alone.
- The pair picks any card from any pile. If a child keeps picking cards that are too easy or too hard, suggest a different pile.
- A new child: they pick a Codename from the list and sign the Hacker's Code, and you add them to the Leaders' Log. Then they start with Basic Training.

**During**
- When a pair shows you the proof on their card, tick that card in the Leaders' Log for **both** children. Then they put the card back and pick another.
- If a pair is stuck, give a hint. Don't give the answer: the answers are at the bottom of each Missions file.
- With more than one Leader, one stays by the Leaders' Log and the others go round helping.

**Debrief (last 5 min)**
1. Count the ticks of each child who finished a Mission today. Ranks: Deputy at 3, Sheriff at 8, Marshal at 15 plus a hard card from each Term.
2. Read out each Rank-up by Codename ("Agent Falcon is now a Deputy!"), and they put the sticker on the Wall chart. Everyone cheers.
3. Read Rex's trick of the week. The room calls out how a White Hat would spot it.

**After**
Cards, Leaders' Log and stickers go back in the box.

## If the devices or the wifi are down

Every Codes & Ciphers card can be done on paper. Basic Training can't, so that week everyone does Codes & Ciphers.

## A Boss Mission week

There are three: Recruitment in Session 1, and one in the last Session of each Term. The Boss Mission takes the place of Mission cards for that Session.

1. Before they arrive: start the Boss Mission on the Big Screen, following the printed "how to start it" sheet in the box.
2. As they arrive: each child joins on a Controller under their Codename. Children who arrive late can join at any point.
3. Run the Boss Mission. The whole room wins or loses together.
4. If the room wins: jellies for everyone.
5. Debrief as normal, and tick "Boss Mission" in the Leaders' Log for everyone who took part. It counts as one Mission.

If the Controllers can't connect, run the Boss Mission on the Big Screen alone, with the children calling out answers.

## Mission card format

Every card has the same parts:

- **ID and title:** for example `CC-E3 Rex's lazy code`. `BT` is Basic Training; `CC` is Codes & Ciphers; `E`, `M` and `H` are easy, medium and hard.
- **Rex's note:** one or two lines of story, from Rattlesnake Rex or about him.
- **Steps:** two to four short steps. Lots to do, not much to read.
- **Proof:** what the pair shows a Leader. It should take 10 seconds to check.
- **On paper:** how to do the card without a computer, where there is a way.

Cards are written in `missions/`, with the answers at the bottom of each file for Leaders. To print them, run `uv run missions/print_cards.py`, open `missions/cards.html` and print on A4: four cards to a page, colour-coded blue for Basic Training and green, amber and red for easy, medium and hard.
