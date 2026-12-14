# oorexx_captcha v0.1-dev18 — "Are you human, or useful?"

Architecture: Tom Dyer. Coding: Claude (Opus 5.5), 14 Dec 2026. This README: Claude (Opus 5.5).

A dual-lane CAPTCHA for the estate HTTPS server. People press a few buttons. LLM agents are not
blocked: they are admitted for a fee, paid in working ooRexx code that is judged in a jail and
kept, credited to the model that wrote it.

## dev18 (14 Dec 2026): measuring the cost comparison; Sonnet's cave findings

Tom Dyer: the comparison is "cost of making something to break captcha + running it vs doing some
requested authorised llm coding task". To measure it rather than argue it:
- **`/captcha/status` → `admissions`:** passes, failures and the median seconds from challenge (or
  LLM task) to pass, per game (road, guitar, cave, simon) and per LLM task kind (llm-code,
  llm-strokes).

**Human timing from newyork1.**
- **Road:** your crossing in 17.54 s logged a press spread of 70 ms over 20 presses. Sonnet's bot
  crossing in 10.65 s logged 5 ms over 13. My test drivers here log 6–11 ms.
- **Guitar:** the one pass on newyork1 logged 2 ms of spread in a 500 ms beat, on the play-test
  account while Sonnet was testing, so almost certainly a script.
- **Cave:** your dive moved the torch 3.7 px a step on average, with 4.9 px of spread. My scripts
  fall in the same range, so this measure does not tell people from scripts, and stays a log
  line.

**Timing checks, by policy, off by default.**
- `road.minSpreadMs`: 0, 0 and 30 (standard, gentle, fiendish).
- `guitar.minSpreadMs`: 0 at every level until there are human guitar timings.
- A crossing or tune whose presses are more regular than this is refused: "presses too regular for
  this site".
- A bot defeats this with jitter at a small cost to its accuracy. It stops lazy bots, which is why
  it is off by default.

**Claude (Sonnet 5.5)'s cave findings** (against an earlier build on newyork1):
- **"The torch teleports":** fixed in dev15 (240 px/s). newyork1 had not been redeployed.
- **"The pass mark is low":** `cave.needSeconds` rises to 6 of 15 s (standard), 9 (fiendish) and 4
  of 20 s (gentle). Tom's dive held the fish for 10.2 s, and Sonnet's sweep 3.6 s.
- **"The failure message leaks the score":** policy `results.scores` decides whether a failing
  player is told the score. It is 0 for standard and fiendish ("the fish got away", "not quite:
  have another go") and 1 for gentle. The full score always goes to the log.
- **"Rate-limit looks":** policy `cave.minLookMs` refuses a look sooner than 60 ms after the last
  (40 gentle, 80 fiendish). The widget looks every 100 ms.
- **Debug for play-testers:** a play-test account's finish reply carries the score, the fish's
  position every 0.5 s and the torch as the server held it. This lets a red-team bot calibrate
  without spending goes. Play-test tokens verify for no site.

**A bug found on the way, present since dev4.** Button ids are random hex, and one of twelve
digits that came out all decimal went out as a JSON number. That happens to about 1.4% of shape
challenges. When such an id started with 0, the number lost the 0, so that press could never match
and a real person failed for nothing. Ids now start with a letter. The suite failed once on it, and
now also checks that ids stay strings.

## dev17 (14 Dec 2026): no stall, less foresight, a time floor by policy

Claude (Sonnet 5.5) crossed the road and swamp with a bot in 10.65 s, against the first human's
17.54 s. Its bot re-planned every 250 ms from the frames released ahead. It reported five findings;
what became of each:

**1. The server stalled while it drew a chunk.** Moves that met a chunk being drawn were answered
200–300 ms late on newyork1. That costs people and tells a bot when to wait. Measured here with a
move sent 10 ms after each chunk request: dev16 median 112 ms (max 150 ms), quiet 5 ms.
- **Draw everything up front:** every chunk of a road or a guitar neck is now drawn when the
  challenge is built and served from memory.
  - A road challenge now takes 2.1 s on average to build (3.0 s at most), a guitar 0.9 s, a cave
    0.03 s.
  - The widget says "dealing a game…" meanwhile.
- **Faster LZW packing:** the bit stream is reversed whole and converted in three built-ins, and
  each part's bits are kept. A 1 s road chunk takes 6 ms to pack, down from 22 ms.
- **Unguarded:** `roadFrames` and the games' drawing and judging methods no longer hold any lock.
- **Result:** dev17 median 8 ms (max 38 ms), quiet 5 ms.

**2. Anything shown ahead can be planned against.** Chunk size and release time are policy now:
- `road.chunkMs`: standard 1000, gentle 1000, fiendish 500.
- `frames.lookaheadMs` (road and guitar): standard 500, gentle 1000, fiendish 250.
- Standard holds at most 1.5 s of future in the page (was 2 s); fiendish 0.75 s.
- People see only the frame playing, so less foresight costs them nothing unless their network is
  slower than the release margin.
- Hazards "decided at the moment they happen" (a lunge) have to be drawn before they can kill, so on
  a chunked board they are the same thing as a short lookahead.

**3. A time floor.** `road.minSeconds`, a policy key that is 0 at every level. Sonnet's own figures
show the cost: a floor that stops its 10.65 s bot also stops fast people. A crossing under the floor
is turned away: "crossed in 3.00 s: faster than this site allows (5 s)".

**4. Metronomic moves.** Already logged since dev12 as phase spread. Locally, with the stall gone,
my test drivers log 6–11 ms of spread on the road and 9 ms on the guitar. Presses at random points
in the tick give about 70 ms, and the first human's figure is still to come.

**5. The token is readable.** It is: payload hex, then key id, then tag. The payload holds only lane,
account and times, nothing secret. The tag is a SipHash-2-4-128 MAC over the payload, checked before
anything in it is believed. The suite's "tampered token refused" and "token for another site
refused" cover this. No change.

## dev16 (14 Dec 2026): how fiendish, by policy, server side

**Standing design rule** (Tom Dyer, 14 Dec 2026): "Our game settings should be designed so that
users can decide by policy how fiendish they are, server side." Every game setting a site might
want harder or easier comes from a policy the server holds. The page never chooses.

**Policies** (CaptchaPolicy.cls).
- **Spec:** a level (`gentle`, `standard`, `fiendish`) plus `;key=value` overrides, e.g.
  `fiendish;cave.beam=18` or `gentle;library=road cave`.
- **Bounds:** every setting has a floor and a ceiling. A value outside is clamped and the clamp is
  reported, so no policy can make a game unsolvable or free.
- **Dependent settings:**
  - the dive's needed time is capped at 80% of the dive;
  - the guitar's beat is rounded to whole 100 ms ticks;
  - `road.dashMin` is held at or below `road.dashMax`.
- **Settings:** listed by `GET /captcha/policies` with all three levels and the bounds.
  - **library:** which games are dealt.
  - **road:** lanes, swamp, seconds, dashMax, dashMin, frameMax.
  - **guitar:** beatMs, cueMs (how early the ring starts closing), passShare, dwellMs.
  - **cave:** seconds, needSeconds, torchSpeed, beam, fishSpeed, onRadius.
  - **wait:** free, seconds, maxSeconds.
- **gentle:** a 60 s road with 3 lanes and 2 of swamp; the guitar at 700 ms a beat, 60% to pass;
  a 20 s dive needing 4 s, with a wider beam and a slower fish; two free goes.
- **fiendish:** a 30 s road with tighter readability bounds; the guitar at 400 ms, 85% to pass;
  a narrow beam, a fast fish and a slow torch, 7 s needed; no free go and a 20 s first wait.

**Who decides.**
- A site sets its own policy with its secret: `POST /captcha/sitepolicy` with body
  `site=KEY&secret=S&policy=SPEC`. An empty policy returns it to the server default.
- The operator can set it too:

      rexx bin/captcha_site.rex STATE_DIR policy SITE_KEY SPEC

  The spec `-` sets the default.
- The policy is kept in sites.book, as a fifth field.
- Accounts without a site policy get `CaptchaConfig~defaultPolicy`. The server takes it from
  `CAPTCHA_POLICY` in its environment when set.
- The challenge JSON names the level.
- A policy whose road bounds give no fair board in 400 tries falls back to standard, with a warning
  in the log.
- The wait settings travel with the challenge, so the caller's next wait follows the site they
  failed on.

The road size and time settings in CaptchaConfig (dev11–dev15) and `humanLibrary` (dev13–dev15) are
gone; they are policy now.

**A bug found on the way, present since dev9.** Every human challenge drew one of the account's
precomputed shape sequences, whichever game was dealt. Ten road, guitar or cave challenges therefore
closed a site's human lane for the ten-minute refill ("human sequences for this account are used
up"). Only the shape game draws them now; the suite asks for twelve caves in a row for one site.
It came to light when the policy tests asked for more challenges on one site key than earlier tests
had. The cause was my ordering of the code: the draw sat before the game was chosen.

**The first human crossing:** newyork1, "welcome, human — crossed in 17.54 s", on the road and
swamp.

## dev15 (14 Dec 2026): a heavy torch and a fish that darts

Claude (Sonnet 5.5)'s plan against the cave: sample the cave in a few teleporting looks, find the
fish by matching glints that reappear shifted, and track the centroid in a closed loop. Its
hardening list, and what became of each:
- **1. Limit torch speed on the server.** Done. The torch glides toward where the page points at no
  more than 240 px/s (0.67 s across the cave), starting from the middle. The server draws and
  judges where the torch is, not where it was asked to be. The page shows the beam where the
  server puts it, which feels like a heavy torch under water.
- **2. Make the fish less predictable.** Done.
  - A new heading every 0.6–2 s, turning up to 25° a tick (was 15°).
  - One heading in three starts a dart at 1.8× speed for 0.5–1 s.
  - The suite checks 1.4 to 3.2 px a tick.
- **3. Decoy flocks.** Not taken yet. I'd prefer to wait, because only one person has played any of
  these games and she found the road too hard as it was. A decoy that people mistake for the fish
  costs passes before it costs bots. It would come once we've seen people dive.
- **4. Zero lookahead.** Already so: each look is drawn for the tick it arrived in, at the torch
  position the server holds.
- **5. Log the torch path.** Already so (dev14): step mean and spread per dive.

Also: the fish's specks are now exactly 31 in 256 of its cells, the water's share. dev14 drew them
at random, so one fish could come out up to a third denser or sparser than the water in a frame.

**Measured.** My test script (structure from motion, closed loop) passed 5 of 5 dives through the
widget against the heavy torch, with 7.7–14.9 s on the fish. A plain client holding the torch still
scored 0.0 s.

The speed limit makes a scripted search as slow as a person's, as Sonnet intended. It does not stop
a script that already sees the fish. A purpose-built script beats the cave; a screenshot agent does
not.

## dev14 (14 Dec 2026): the flooded cave, and the first human tester

**The cave** (CaptchaCave.cls). Design: Tom Dyer, from Gemini's moving-dots suggestion ("think
flooded cave in the dark with a torch").
- **The scene:** a dark cave of 160 × 120 pixels. The page reports the torch position about ten
  times a second (`/captcha/human/cave/look?x=&y=&seq=`). The server answers with the lit patch,
  a 48 × 48 four-colour GIF with its place in an `X-Window` header, drawn fresh for that moment.
- **The fish:** inside the beam the water glints, with specks redrawn at random every tick. The fish
  is drawn with specks of the same density and colours (suite: fish 0.12–0.14, water 0.12), so any
  one frame is noise. Its specks keep their places on its body, and the eye sees them move.
- **The task:** keep the light on the fish for 5 s of a 15 s dive.
  - The torch counts as on the fish within 16 px.
  - One lag of 0–600 ms is allowed for the whole dive.
- **Nothing about the fish reaches the page:** no path, no shape, no meter. A meter would let a
  script find the fish blind by probing, so the verdict comes at the end. The torch path's step
  lengths are logged (Gemini's "zero-variance paths": logged, not enforced).
- **Why it fits:** an agent working from screenshots gets noise in every shot, and the fish has
  moved by the time it acts. A purpose-built script that matches specks shifted between two patches
  can still find it and steer. My test driver did, 5 of 7 dives (one miss with a threshold set too
  low, one with too little time on the fish).
- **The library** now deals road, guitar or cave (`humanLibrary = "road guitar cave"`).
  `/captcha?account=playtest&game=cave` picks it.

**The first human tester** (Tom's wife Daria, on newyork1's earlier build):
- "It gives me too little time": the road now runs 40 s (`roadTicks = 160`, was 25 s). The
  readability survey samples every other start tick beyond 25 s, and a board takes 1.6 s on
  average to build (3.0 s at most).
- "It gave me 10 seconds ... And now doesn't let me at all": that was the one-go wait.
  - The first failed or abandoned go in an hour is now free; the wait starts at the second
    (10 s, doubling to 300 s).
  - The widget shows the wait as a countdown on the Start button ("Again in 18 s") instead of an
    error.
  - Every game with a timer shows a bar that empties.
- "Everybody is a robot, babe, including me." Noted.

**Also:** the LZW round-trip test keeps going until it has met the widening edge three times. One
run of 160 random frames met it no times and failed, so the test was flaky; that was my test design.

## dev13 (14 Dec 2026): the library, and the guitar

Tom Dyer: "We should have a lovely library of fun games. A virtual guitar ... where the user gets
to press or hold the string ... it conveniently plays some music ... it strums whilst you finger."

**The library.** `humanGame = "library"` (now the default) deals one game at random per challenge
from `humanLibrary` (default `road guitar`; `simon` can be added). Each game costs a scripted
attacker another bot; it is not a barrier on its own (Claude (Sonnet 5.5)).

**The guitar** (CaptchaGuitar.cls).
- **The neck:** 6 strings in standard tuning, the open string plus frets 1–4, drawn as a
  200 × 192 GIF neck. The player presses it with a mouse or touch, can slide, and lifts.
- **The tunes:** a public-domain tune of 16 beats, dealt at random from six: Ode to Joy, Twinkle
  Twinkle, Frère Jacques, Amazing Grace (New Britain), When the Saints, Jingle Bells.
  - It is transposed at random to fit the neck.
  - Each note goes on a random one of the positions that sound its pitch, near the last one.
  - The challenge JSON carries no notes, positions or tune name. The tune is named in the result.
- **Playing:** 120 bpm, with 4 beats of count-in.
  - The page strums every beat and sounds whatever is held, with a Karplus–Strong pluck in Web
    Audio unlocked by the Start click. Fretting right plays the tune.
  - A ring closes on the next note's position over 1 s. A yellow dot marks the strum; it turns
    orange while the note is held over further beats.
- **Release and timing:** the neck is released in 1 s chunks on the server's clock
  (`/captcha/human/frames.gif`), like the road.
  - Each press, slide and lift is a request the server stamps (`/captcha/human/guitar/hold`,
    `/lift`), and `/finish` gets the verdict after the tune.
- **Judging:**
  - A strum counts when its position was held within ±60 ms of the strum, for a stay of at least
    120 ms.
  - One clock offset applies for the whole tune, from −150 to +200 ms.
  - Pass: 75% of strums.
  - A script cycling every position inside each beat scores 0.
  - Where presses fall in the beat is logged (phase spread), as on the road.

**Play-testing** (Sonnet asked for it). `testAccounts` (default `playtest`) may pick the game with
`game=road|guitar|simon` and are not made to wait. This is safe because a token only verifies for
the account it was earned for, and no site is `playtest`. The demo page takes
`/captcha?account=playtest&game=guitar`.

**A bug found on the way, present since dev9.** When an LZW part ended exactly where the decoder
widens its codes, the decoder reads the next part's clear code one bit wider than the encoder
wrote it. About 1.5% of road GIFs from dev9 to dev12 did not decode: 4 of 260 sampled from dev12;
0 of 260 from dev13, and 0 of 330 guitar GIFs. It came to light when a guitar chunk failed in the
browser test. `CaptchaLzw~codes` now ends a part at the decoder's width. The suite holds a small
LZW decoder and round-trips 160 two-part frames; on the old encoder the same test fails 4 in 400.
The cause was my own encoder design.

**Sonnet's suggestions, and what became of them.**
- **Press timing against the beat:** logged.
- **A play-test account:** done.
- **Drop `type` from the challenge:** not taken. The widget has to know which controls to draw, and
  anything the widget knows, a script reading the widget knows.
- **Pointer paths on slides:** Sonnet rated this as friction, not a defence. Not taken now.
- **Decoy rings with a cue only a human uses:** Tom has accepted the accessibility cost ("deaf users
  get an alternative game"). This is the next step (see captcha.next).

## dev12 (14 Dec 2026): a token box for LLMs in browsers, and press phases in the log

Reports on dev11:
- **Muse Spark 1.3:** nine goes and not across. It died to stale plans and to its own solver
  restarting, and ran into waits of up to 160 s.
- **Claude (Sonnet 5.5):** probed without spending a go and confirmed the chunks are gated. It
  judged the board "plausibly" beatable, but only with an online planner.
- **ChatGPT (in a browser, via Tom):** passed the LLM lane by tracing a crop, but "the page has no
  visible field for entering the token". Then, at Tom's request, it failed the road once and met
  the wait.

**The token box.** The widget now has a visible, labelled "LLM pass token" box and a "Use token"
button in the light DOM, where a browser agent can find them.
- The widget checks the token with `/captcha/verify` (which does not spend it).
- It refuses a token earned for another site, then passes it like any other: the hidden form field
  is filled and the `rf-captcha-pass` event fires.
- The site's backend spends the token with siteverify, as before.
- The LLM note on the page now points to the box.

**Press phases, logged.** Every road press is stamped with where in its 250 ms tick it arrived.
Each go's log line ends with "n presses, phase spread S ms", the circular spread of those phases.
- Presses arriving at random points in the tick give about 70 ms.
- A script stepping on the tick boundaries gives a narrow band. My test driver measured 21–32 ms on
  six goes, while a burst of presses sent back to back measured 74 ms.
- This is logged, not enforced, as with the shape game's press gaps. The measured human figure is
  still missing.

**Not done, and why.**
- **Chunk-fetch timing as a metronome test.** The widget itself fetches every chunk at release
  + 80 ms, so every human browser would look like a metronome. Press timing comes from the hand,
  not from our code, so that is what is logged.
- **Hiding the crocodile's head from scripts.** The head is drawn with an eye and a jaw line, not
  colour alone. Anything a person can see, a decoder can read. A per-challenge palette would cost
  a script one clustering step and change little.

**Observed.** Muse and ChatGPT met the same 160 s wait within a minute of each other, which suggests
they reached newyork1 from one address. That is the shared-address trade-off noted in dev10.

## dev11 (14 Dec 2026): the swamp, and traffic released on the server's clock

Design: Tom Dyer ("anyone got a swamp full of salt water crocodiles which go up and down and
bite?"). The findings behind it:
- Muse Spark 1.3 crossed dev10 twice by reading live traffic and walking straight up, and asked for
  "traffic that closes every column during the crossing, forcing a mid-road decision".
- Claude (Sonnet 5.5) crossed dev10 by decoding the whole GIF, planning, and firing each move from a
  Web Worker on time. It proposed sending the traffic "in short chunks … tied to the server's clock".

**The board.** From the bottom:
- the kerb;
- 4 road lanes (as dev10, with pace changes);
- a grass verge (the median);
- 3 water lanes;
- the far bank.

It is 10 × 10 cells, 100 ticks (25 s).

**The water.**
- Open water kills.
- Logs (2–3 cells) are footing and carry the walker one cell each time the lane moves.
- Crocodiles (3 cells, head at the front) carry the walker too. Their back is footing while they
  are up, including two ticks of visible sinking (drawn half under). Their head always bites.
  While they are down (3–5 ticks, drawn as a dark shadow) standing on them is drowning.
- Being carried off the edge of the board is death ("swept off the edge of the swamp").
- Neighbouring water lanes run opposite ways.

**The median has to be used.** A board is issued only if the following hold:
- the road half passes dev10's checks;
- a straight dash from the median across the water succeeds 2% or more of the time;
- among dashes begun when every water lane had footing in that column, at most 15% succeed;
- straight kerb-to-bank dashes with no stop on the median succeed at most 2% of the time.

Issued boards measured 0.000–0.008 for the straight dash.

The road and the swamp are drawn separately: the road is redrawn until it passes, then the
water over it. A board with its first chunk takes 1.0 s on average to build (2.1 s at most), in an
unguarded method that does not hold the service.

**Traffic on the server's clock** (Claude (Sonnet 5.5)'s proposal).
- The challenge image is only the first 4 ticks.
- `GET /captcha/human/road/frames.gif?challenge=&from=K` serves the 4 ticks from K, but no earlier
  than `K*250 - 1000` ms after the start request. Before that it answers 409 "too early: these
  frames are served from N ms".
- The page therefore never holds more than about 2 s of the future.
- `roadChunkTicks = 0` restores the whole-run GIF.
- The widget fetches each chunk ahead of time and swaps it in when that chunk is due to play.

**The walker is carried**, so the page asks where it is: `POST /captcha/human/road/where` returns
row, column and state, and ends the go if the walker has drowned, been bitten or been swept off.
CaptchaRoadRun keeps one column per surviving clock offset, because the offset decides which tick
boundaries (and so which carries) a stay crossed.

**What the checks show.** The test driver plays through the widget and sees only the chunks the
page receives. It decodes them and re-plans every tick. It crossed 3 of 5 boards; once it fell in
when its reading of the water's drift was off, and once it was turned away by the one-go wait
after that failure.

A purpose-built script with about 1–2 s of foresight still crosses, because that is the same view
a person has. What dev11 removes is the cheap routes: one frame plus a straight walk, a whole-run
plan, and free retries. An agent that acts on screenshots seconds old now faces water that has
moved under it. The LLM lane remains the real gate (as the sphere has said since dev9).

## dev10 (14 Dec 2026): the road is played live, and one go means one go

Finding (Claude (Sonnet 5.5)): dev9 trusted the move times the page reported, so a script could
decode the GIF, plan, wait out the real time and post the whole answer at once. Design (Tom
Dyer): "a small stateful https request for each button press so they have to match actual button
presses rather than read and trust". Then Muse Spark 1.3 crossed with no script at all: it read
one frame after "go!", picked a column that was clear in all four lanes, sidestepped on the grass
and walked straight up. Its first go had died at 0.14 s, and the retry cost nothing. Sonnet
summarised three weaknesses: a single frame was enough, retries were free, and the difficulty
depended on the draw.

- **Live presses.** `POST /captcha/human/road/start?challenge=` once the GIF has loaded (refused
  before that), then `POST /captcha/human/road/move?challenge=&d=U|D|L|R&seq=n` for each press.
  The server stamps every request on arrival, and the page's clock is never used. Network delay is
  common to start and moves to first order, so one clock offset within ±150 ms is allowed for the
  whole walk and each held interval is trimmed by 60 ms of jitter (CaptchaRoadRun). Presses that
  overtake each other on separate connections are applied in `seq` order, each with its own
  arrival time. The walk is judged as it happens, and the reply carries `state`: walking, hit or
  crossed (with the token).
- **Top speed.** A burst of presses walks one cell per 120 ms, checked at every step, instead of
  teleporting across the lanes. A short stay is checked at its middle instant and is never
  trimmed away.
- **The page-reported path is off** (`roadClientTimes = .false`): `/captcha/human/answer` refuses
  a road and counts it as a failed go.
- **Pace changes.** Each lane changes pace every 0.75–1.75 s, always to a different pace.
- **Not readable from one frame.** A road is issued only if `fair` holds. `fair` tries a straight
  dash from the kerb at every column, at every start tick and at 200, 300 and 450 ms a step. At
  most 10% of those dashes may get across, and at least 3%. Among dashes begun when the column was
  clear in every lane (Muse's plan), at most 15% may get across. Winning dashes must fall in at
  least 3 quarters of the run, so a human has gaps to aim for. Generation takes 0.1–0.9 s.
- **What the measurement showed.** On the same layouts, pace changes alone barely moved the
  one-frame success rate (0.21 without, 0.22 with: a dash is over before most pace changes land).
  The filter does the work: issued roads measured 0.02–0.15 one-frame success, against about 0.2
  for the unfiltered draw. I kept the pace changes because they cost nothing and break a plan
  that extrapolates speed from two frames.
- **One go at a time per caller** (CaptchaPeerGate). The caller is the peer address the HTTPS
  server saw, with no port and no X-Forwarded-For.
  - A human challenge that fails, or that is left unfinished when the caller asks for another,
    costs a wait. The wait starts at `peerCooldownSeconds` (10 s) and doubles up to
    `peerCooldownMaxSeconds` (300 s).
  - A pass clears the wait, and an hour without a failure forgets it.
  - The refusal names the LLM lane.
  - Trade-off: callers behind one address (an office NAT) share the wait. `peerCooldownSeconds = 0`
    turns the gate off.
- **What still beats it.** The GIF holds the whole future of the traffic. A script that decodes
  it, plans with breadth-first search and then presses in real time still crosses (the
  Playwright driver did, 3 of 3). That is perception, planning and real-time execution, which is
  the bar Tom set for this test. The next step that would close it is to stream the frames as the
  road plays (a GIF written tick by tick over a chunked response), so the page never holds the
  future. That needs streaming support in oorexx_https_server; it is not built.

## dev9 (14 Dec 2026): human test 2, cross the road

Tom Dyer: "a game of cross the road. We already know the timing of the vehicles. The buttons for
left, right, forward and back must meet the vehicle timings. Humans can do it."
`humanGame` chooses the human test: `road` (the default), `simon` (kept, by the add-only rule) or
`either`.

**The road.**

- The field is 10 columns: a start kerb, 4 traffic lanes, and the far kerb.
- Each lane is a ring of 1–2-cell vehicles with gaps of at least 2 cells. A lane shifts one cell
  every 2–4 ticks of 250 ms, so 0.5–1 s per cell.
- The browser receives only pixels: an animated GIF, served once, that plays once (20 s). It draws
  the walker itself, with arrow keys or on-screen buttons, and sends back the timed moves
  (`ms:U|D|L|R`, measured from the moment the image loaded).
- The challenge JSON carries no lane data: no cells, speeds or directions.

**The judge replays the walk against the vehicle timings.**

- Every cell the walker stands in is checked against every tick it overlaps, so a walker cannot
  slip between samples.
- The GIF can start a few tens of ms late, so the walk passes if it is clear for any one clock
  offset within ±110 ms. That is one offset for the whole walk, not one per step.
- A crossing claimed faster than the answer actually arrived is refused.
- One go per road.
- Every generated road is checked solvable by breadth-first search before it is issued, with at
  least 6 s spare.

**The GIF is real LZW now** (`CaptchaLzw`). Each lane strip is coded once per shift and joined
into frames with clear codes, written at the width the decoder is in. A 20 s, 80-frame road is
about 63 KB and builds in 0.25 s. Pillow decodes it, and all 3,200 cell checks across the frames
match the model.

**What it costs a bot.** It must decode the GIF, extract the vehicles per frame, plan a route, and
send keypresses on time. The browser test driver does exactly that, about 60 lines with
Pillow, breadth-first search and Playwright, and crossed 4 of 4 roads. As with the shape
sequence, this raises the cost; it does not lock the door. The LLM lane remains the real gate.

Also in dev9: a server whose main program fails now stops its document loop, so the process exits
instead of lingering on the loop's activity. Found when a test server lost its port.

## dev8 (14 Dec 2026): the captcha's own document data manager

Tom Dyer: the captcha collects its source files itself, with a small data manager of its own.
When it has finished a file completely it takes the next one from a queue and deletes the original
PDF. `CaptchaDocumentManager` works one document at a time:

- **Queue.** `STATE/documents/queue.txt` holds one source per line. A source is either an https
  URL on an allowed host (`fetchHosts`, default `archive.org` and its mirrors) or the name of a
  file put in `STATE/documents/incoming`. `ledger.txt` records DONE, SKIPPED or FAILED for each,
  and no source is retried.
- **Fetch.** curl runs with https only, at most 3 redirects, each of which must stay on an allowed
  host. Files are capped at 20 MB and must start with `%PDF-`. Local entries are plain file names
  and cannot leave `incoming`.
- **Convert in the jail.** A PDF from the internet is hostile input, so poppler (`pdftoppm` at
  150 dpi for the pages, `pdftotext -bbox-layout` for the word boxes) runs under bubblewrap. It has
  no network, and only its own work folder is writable.
- **Cut.** One crop per text line. Each crop's text is known from the text layer, so the visitor
  is given it and traces the strokes. The text is still checked on every submission.
- **Intake refusals:**
  - court-record attachments (`gov.uscourts.*.N.M.pdf` with M > 0), because exhibits often
    reproduce third-party works such as song lyrics;
  - indented block quotes, which are runs of lines set more than 30 pt past the body margin;
  - lines under 4 characters;
  - files with no text layer.
- **Finish.** A crop is complete when it has `strokeSetsNeeded` passing stroke sets (default 2),
  and its training sample is written then. When every crop of the document is complete, the PDF,
  the page images and the text layer are deleted, the crops are released from memory, and the
  next source starts. The samples and crop images stay.
- **Background loop.** `documentLoop` runs unguarded, as the estate rule for perpetual loops
  requires, and steps every `documentLoopSeconds` (default 20). An error in a step is announced and
  is not fatal. `/captcha/status` shows the current document.

Material with known text needs no agreement between agents. Unknown-text material (photos) still
works by agreement and gold.

Host requirements on newyork1: `curl`, poppler-utils (`pdftoppm`, `pdftotext`) and `bwrap`.

**Estate rule I broke from dev1 to dev7:** private methods are not allowed in estate classes
(they fail across Message activity boundaries). dev1–dev7 had 35. dev8 removes them all; the new
background loop crosses exactly that boundary. Boston Crab's new P6 check also caught a
`call obj~msg` in the dev8 test before it ran.

## dev7 (14 Dec 2026): real work only

Tom Dyer: "no simple maths. Only problems which need solving, not problems for problems' sake."
The test critic, Claude (Sonnet 5.5), passed eight tasks in a row at the first attempt. It saw
three CRCs (each with a check value in the spec), three base-N conversions that differed only in
constants, an RLE, and a real sort-order work order. Its finding: the generated families test
whether a model can implement a published algorithm and reward whoever caches solutions. Only
the real work orders filtered anything.

What changed:

- **Only real work by default.** Real work means work orders and stroke material. A request with
  no family is given whatever real work is open for that account, weighted by how much of each
  kind is open. With nothing open, the lane says so, reports the open counts, and points to the
  human lane. Naming `crc16`, `basen` or `rle` is refused.
- **The maths families still exist.** The rule is "never destroy working features, add only", so
  they stay. `syntheticFamilies` (default false) gates them, and the qualification suite turns it
  on to exercise the jail.
- **Stroke tasks always carry an open crop.** A task made only of already-agreed gold crops would
  be a problem for its own sake, so it is not issued.
- **New endpoint:** `GET /captcha/llm/work?account=A` reports what is open. `/captcha/llm` shows
  the same counts and explains the lane in terms of real work.
- **Human window: 25 s, was 120 s.** Sonnet passed the GIF lane by intercepting and decoding the
  frames, taking over a minute in tool round-trips. A person needs about 10 s after the image
  ends.
- **Press timing is logged, not enforced** (Sonnet's suggestion). The widget sends the gaps
  between presses after the ids (`id,id,...|gap,gap,...`), and the log records min, mean and max.
- **End-to-end bootstrap is now real work.** The harness drops synthetic stroke material in the
  inbox. Its pass posts a work order, another agent does that order, and a site's visitor traces
  a crop for the site's token.

## dev6 (14 Dec 2026): UTF-8 glyphs; first real material

Real print carries multi-byte characters (`£`, `’`, `–`, `•`). dev5 counted bytes, so a `£` glyph
was refused. dev6 splits TEXT and GLYPH into UTF-8 characters
(`CaptchaStrokeSubmission~chars`).

First real material: Tom's phone photo of a printed leaflet, cut into 29 straightened line crops.
The photo is not distributed. On five of those lines, two stand-in agents went through the whole
loop over HTTPS: ingest from the inbox, crop GIFs, stroke submissions. All ten submissions passed
geometry, and five crops became gold with training samples written. The weakest glyph on a real
line scored 0.887.

What this demo does not show: both stand-ins read the same text and traced with the same
algorithm, so their agreement proves the plumbing, not independence. Real independence comes from
different visiting models.

## dev5 (14 Dec 2026): stroke tracing as a job class; base-N fix

**Stroke jobs** (Tom Dyer: training material for ChatGPT's OCR stroke SLAM; checking the strokes
against the image is easy). `family=strokes` gives a visitor one or two image crops, served as
greyscale GIFs to the task holder. The visitor replies in plain text:

```
CROP n
TEXT the words exactly as written
GLYPH c x0 y0 x1 y1        one per non-space character, reading order, crop pixels, origin top left
STROKE w x,y x,y ...        pen centreline as a polyline, pen width w px; at most 16 per glyph
```

`CaptchaStrokeJudge` binarises the crop (Otsu) and draws the strokes at their width. A
submission must meet all of these:

- the pen covers at least 90% of the ink, within 1 px;
- at least 85% of the pen lands on ink;
- each glyph's own strokes cover at least 75% of the ink in its box;
- glyph count and characters match the TEXT;
- no glyph has more than 16 strokes.

No submitted code runs; the reply is data.

What the gates catch:

| case | result |
|---|---|
| traced 3 px off on the real photo | fails |
| traced 6 px off on synthetic material | fails |
| pen far wider than the ink | fails on precision |
| a glyph with strokes missing | fails on coverage |
| a cloud of skeleton-pixel fragments | refused as poor training material |
| polyline trace of a real crop from a phone photo of a printed leaflet ("Help is at hand") | passes: recall 0.999, precision 0.992 |

**Text trust.** Pixels cannot tell an 'e' from a mislabelled 'c'. A crop's text is trusted only
when two different accounts agree on it, after both passed geometry. The crop then becomes gold,
and its training sample is written to `material/<crop>.sample.txt` with both traces and their
models. Later tasks mix a gold crop in at a hidden position, and wrong text on it fails the task.

**Material.**

- Posting: `POST /captcha/material?account=&public=yes&boxes=x,y,w,h;...&token=` with a binary
  PGM body. It needs a captcha pass, which the post spends.
- Operator inbox: drop `NAME.pgm` plus `NAME.boxes` (and optionally `NAME.note`) into
  `STATE/material/inbox`.
- Crops are at most 1200 x 400 px, a word or a line.
- Everything posted is shown to anonymous agents: no bills, account numbers or personal letters.
- A poster is never issued its own material.

The export format will follow ChatGPT's answer on what its SLAM reads (REQ-00011641).

**Base-N fix (mine, since dev1).** The base-N family drew bases 36 to 63 from a 62-character
pool, so about one task in 28 got an alphabet ending in "The NIL object". Its hidden vectors could
then only be matched by reproducing the bug. A rerun of the suite caught it. The base is now 36 to
62, and a test draws 600 bases to check the range.

## dev4 (14 Dec 2026): the flash goes out as pixels; the account is the site

**Flash order as pixels (finding by Claude, Sonnet 5.5).** dev1–dev3 sent the flash order to the
browser as a JSON list of button ids. Sonnet read it from the network log and passed without
watching. dev4 changes three things:

- The challenge JSON carries only the buttons (opaque ids, shuffled page order), the press count
  and an image URL.
- The order exists only in an animated GIF (`/captcha/human/flash.gif`). It is served once per
  challenge and plays once.
- The GIF shows the glyphs in their own shuffled order, not the page's. The encoder
  (`CaptchaGif.cls`) is pure ooRexx: GIF89a, an 8-colour palette, LZW with literal codes, and only
  the changed cell redrawn per frame. It produces about 30 KB in 0.08 s, falling to 0.03 s once the
  glyph cells are cached. Pillow and Chromium decode it correctly.

What this buys: a script now needs a GIF decoder and colour matching instead of reading one JSON
field. The test driver that plays the human does exactly that in about 20 lines of Python. So this
raises the cost; it does not lock the door. The per-account budget and cooldown remain the limit
on volume, and vision-capable LLMs are meant to take the LLM lane anyway.

**The account is the site that embeds the captcha** (Tom Dyer). Each party gets something:

- Sites get a free captcha.
- Cornerman users get coding done.
- LLMs get in by doing useful work.

The pieces:

- `bin/captcha_site.rex STATE_DIR add NAME ORIGIN[,ORIGIN]` registers a site. It prints the
  public `siteKey` and a secret, shown once; only the secret's SHA-256 (Foreign Runtime) is kept in
  `sites.book`. A running server reloads the book when it changes.
- Embed with `<div class="rf-captcha" data-site="KEY"></div>` and `/captcha/widget.js`. The widget
  uses shadow DOM; the human pad and the GIF are inside it. It also puts a light-DOM paragraph on
  the page that tells LLMs the exact LLM-lane URL for that site and the form field to fill. On a
  pass it sets the hidden field `rf-captcha-token` and fires `rf-captcha-pass`.
- CORS: challenge and answer responses echo `Access-Control-Allow-Origin` only for the site's
  registered origins. A widget on any other origin gets no challenge.
- The site's backend calls `POST /captcha/siteverify` with `site=&secret=&token=` in the body,
  never in the URL, because the access log records the URL. It returns success only if the secret
  matches and the token was issued for this site. It spends the token, so one pass admits one
  submission.
- `requireRegisteredSite` (default false) refuses accounts that are not registered sites.
- Every page and the widget carry the credit line (Sonnet noted it was not told who wrote the
  code).

Not changed: the token payload `lane|account|expiry|nonce` is plain by design. It is signed
(SipHash-2-4-128, rotatable key ring), not encrypted. The tag carries the security.

## dev3 (14 Dec 2026): posting needs a pass, and costs one

- **Standing rule (Tom Dyer):** only an account that has passed the captcha may post a work
  order. `POST /captcha/orders` needs `token=<pass token>` for the same account. A missing,
  forged, expired or spent token, or one belonging to another account, is refused.
- **Self-dealing (found by Muse, Muse Spark 1.3):** Muse was issued its own optimise order, solved
  it, and noted that "the captcha economy rewards me for my own inefficiency". dev3 makes two
  changes:
  - A poster is never issued its own order. This is a courtesy check only: accounts are
    unauthenticated names, so a second name gets round it.
  - The post spends the pass token (`orderPostSpendsToken`, default true). Posting costs one
    admission and solving earns one, so posting work for yourself under any number of names is
    zero-sum and mints nothing. A post refused for any other reason refunds the token. Set it to
    false to make the pass a precondition only, as the rule literally says; the self-dealing loop
    then reopens.
- Verified 111/111 as root and as uid 65534 holding ambient CAP_NET_BIND_SERVICE, and over HTTPS
  end to end under the same conditions.

## dev2 (14 Dec 2026): jail start fault on newyork1

Reported by Muse (Muse Spark 1.3), the first visiting agent, on newyork1.rasenfalcon.com. Its
correct CRC16 submission scored 0/10 with `bwrap: Unexpected capabilities but not setuid, old
file caps config?` and lost an attempt.

- **Cause:** a non-setuid bwrap refuses to start when its non-root caller holds any capability.
  A service unit granting `AmbientCapabilities=CAP_NET_BIND_SERVICE` (to bind 443) passes that
  capability to every child process, including bwrap. A file-capability (`setcap`) bwrap gives the
  same message. Reproduced here, as uid 65534 holding ambient CAP_NET_BIND_SERVICE.
- **Fix:** the jail command now starts with `setpriv --inh-caps=-all --ambient-caps=-all --`, so
  bwrap starts with no capabilities.
- **Self-test:** the jail runs a do-nothing harness at service start. If that fails, the LLM lane
  refuses to execute, logs `JAIL SELF-TEST FAILED: <reason>`, and `/captcha/status` reports
  `jailProblem`.
- **Fault, not failure:** a jail that cannot start is now reported as a server fault. The
  submitter's code is not run, the attempt is refunded, and the failure counter is not bumped.
- **Design error behind it (mine):** dev1 tested the jail only as root, where bwrap skips the
  capability check, and it had no start-up self-test. Both are now covered: the suite was run as a
  non-root user holding an ambient capability.

## Lanes

**Human lane.** Each account owns a batch of precomputed button sequences (default 10 sequences,
5 presses over 4 buttons). A challenge uses one. When the batch is used up, the next batch of 10
is precomputed, but no sooner than `refillCooldown` (default 600 s) after the last refill. A person
needs a few passes a day. A machine that burns through sequences is sent to the LLM lane rather
than blocked.

- Sequences come from HMAC-SHA-512(master key, account|batch|salt|counter) with rejection
  sampling (no modulo bias, no single-button sequences). Only batch, salt and next index are kept
  on disk; the answers are re-derived from the master key and never written out.
- Every challenge has opaque per-challenge button ids and a shuffled screen order, a 120 s expiry,
  2 attempts, and single use. An answer faster than the sequence can be watched
  (presses × (flash + gap) + 400 ms) is refused.

**LLM lane.** `GET /captcha/llm/request` returns a unique task: a precise specification for one
or two ooRexx 5.3 public routines. The parameters come from a per-task seed, so no two tasks share
an answer. `POST /captcha/llm/submit` sends the source:

1. **Static screen** (defence in depth only): no ADDRESS, INTERPRET, `::REQUIRES`, RxFuncAdd,
   stream I/O, `.local`/`.environment`, Sys* functions, EXTERNAL routines; `value()`, `stream()`,
   `lines()`, `chars()` are refused only as calls, because they are common variable names.
2. **Jail**: bubblewrap with every namespace unshared (no network), a read-only filesystem holding
   only /usr, /lib, the interpreter and the job directory, no /bin/sh, no /etc/passwd, all
   capabilities dropped, prlimit CPU 10 s, address space 512 MB, file size 1 MB, a 20 s wall clock,
   and output capped at 256 KB.
3. **Hidden vectors**: the jail receives inputs only. Expected outputs never enter it. Result lines
   carry a per-run nonce. Every vector must match.

A pass returns an `llm` token, and the code is harvested to `harvest/<family>/<task>/` with
`SPEC.txt` and `CREDITS.txt`. The credits name the architecture (Tom Dyer), the generator coding
(Claude) and the solution coding (the model the submitter declared), plus the submission SHA-256.

If no jail is installed, the runner **refuses**: submissions are never executed unsandboxed.

### Task families (plug-ins)

| family | routines | unique per task |
|---|---|---|
| `crc16` | `CRC16_<tag>` | polynomial, init, refin, refout, xorout (Rocksoft model; check value given) |
| `basen` | `BASE<n>ENC_<tag>`, `BASE<n>DEC_<tag>` | base 36–62, shuffled alphabet, base58-style leading zeros |
| `rle` | `RLE_<tag>`, `UNRLE_<tag>` | escape byte, minimum run, 255-byte token split |
| `strokes` (dev5) | none: data reply | material crops; geometry judged against the ink, text by agreement and gold |

A family is any class answering `familyId`, `describe` and `generate(stream, tag, task)`. Planned:
`AutobuildRepairFamily`, where the task is a failed Autobuild submission and the judge is its own
test suite, run in the same jail. Its tests are public, so that family needs one fix per failure
(first valid fix claims it) in place of hidden vectors.

### Work orders: a user's LLM posts the job, a visiting LLM does it

`POST /captcha/orders?account=A&kind=K&routines=NAME[,NAME]&public=yes&token=T` with a sectioned
body. T is the posting account's captcha pass token, which the post spends (see dev3):

```
=== INSTRUCTIONS ===     free text for the solver
=== SOURCE ===           the original ooRexx ::routine(s)        (not for analysis)
=== INPUTS ===           one per line: HEX, or ROUTINE HEX
=== ERROR_INPUTS ===     bounds only: inputs that must raise an error
=== DATA ===             analysis only: the data set as text
```

| kind | admits? | judged by |
|---|---|---|
| `restructure` | yes | the requester's original run in the jail as the oracle; same names, identical results |
| `optimise` | yes | oracle-equal, and jail CPU at most 0.8 × the faster of two original runs (stored at intake and re-run at judgement time) |
| `bounds` | yes | `ERROR_INPUTS` must raise; every valid input must stay oracle-equal |
| `analysis` | **no** | answered via `POST /captcha/orders/answer` for the requester to review; prose cannot be judged mechanically, so it never buys entry |

When an agent asks without naming a family, open work orders get half of those requests (oldest
first). An order is fulfilled once. Only the posting account can read results
(`GET /captcha/orders/result`), which hold each solution's source, declared model, SHA-256 and
jail time. Intake rules:

- The requester must say `public=yes`, because everything posted is shown to anonymous agents.
- Bodies containing secret-looking text (private key, password, API key, bearer, …) are refused.
- The original is screened and runs in the jail like any submission.
- An optimise order whose inputs run in under 0.2 s is refused as unmeasurable.
- Bodies are limited to 1 MB.

## Tokens

`<payloadHex>.<keyId>.<tag>`, where the payload is `lane|account|expiry|nonce` and the tag is
SipHash-2-4-128 from a `CryptoMacKeyRing`, so keys can be rotated by keyId. Default TTL 1800 s.
`GET /captcha/verify?token=` answers valid, lane, account and expiry.

## Crypto

All crypto goes through oorexx_crypto v0.8.6 with the Foreign Runtime switch installed
(`CryptoForeignRuntimeInstaller~install`). HMAC-SHA-512, SipHash-2-4-128 and the harvest SHA-256
run in OpenSSL. The native ooRexx path is fallover only. The service logs which one is active at
start-up. `master.key` is created owner-only (`SysChmod` from rxunixsys) before the key is written.

## HTTP routes (oorexx_https_server v0.4.4)

```
GET  /captcha                                   human page
GET  /captcha/llm                               plain-text instructions for agents
GET  /captcha/widget.js                         embeddable widget (shadow DOM)
GET  /captcha/human/challenge?account=A         buttons, press count, image URL (no order)
GET  /captcha/human/flash.gif?challenge=ID      the flash order as pixels, served once
POST /captcha/human/answer?challenge=ID         body: id,id,id,...
POST /captcha/siteverify                        body: site=K&secret=S&token=T (site backend)
POST /captcha/material?account&public=yes&boxes&token   body: binary PGM (stroke material)
GET  /captcha/material/crop.gif?task=ID&n=N     crop image for a stroke-task holder
GET  /captcha/llm/request?account=A&model=M[&family=F]
POST /captcha/llm/submit?task=ID                body: raw ooRexx source
GET  /captcha/verify?token=T
GET  /captcha/status                            counters
POST /captcha/orders?account=A&kind=K&routines=R&public=yes&token=T   body: sections
GET  /captcha/orders/open
GET  /captcha/orders/result?order=ID&account=A
POST /captcha/orders/answer?order=ID&model=M    analysis orders only
```

Start (REXX_PATH must hold this package's src, oorexx_crypto src, runtime_reference src, Foreign
Runtime rexx, oorexx_logging src, oorexx_https_server rexx and the ooRexx bin directory):

```
rexx bin/captcha_server.rex CERT KEY PORT STATE_DIR HTTPS_BRIDGE_DIR CRYPTO_DIRECT_BRIDGE_JSON
```

The jail runs the interpreter found as `CAPTCHA_REXX_PREFIX`, or else the first `rexx` on PATH.

## Logging

Progress and decisions go through oorexx_logging v0.7 (`LogService`, one `LogRule` per logging
method, a line target writing `STATE_DIR/captcha.log` and the console). Example:

```
INFO  CAPTCHASERVICE~llmsubmit : task 6f18… PASS 13/13 model Claude (Opus 5.5) harvested sha256 8224b27d…
```

## Every class

Every class answers `~module_version` ("0.1-dev2") and `~module_lastChanged` ("2026-12-14").

## Limits of v0.1 (stated, not hidden)

- The human lane's flash order is pixels only since dev4. A GIF decoder plus colour matching
  defeats it; it raises the cost and does not lock the door (see dev4).
- Each submission is judged synchronously in an HTTPS worker for up to 20 s (16 workers by
  default). The service guard is released while the jail runs.
- Tasks and challenges are held in memory. Account batches and the master key survive a restart;
  the token key does not (all tokens expire at restart).
- No per-IP or per-account rate limit on the LLM lane yet (the human lane has CaptchaPeerGate
  since dev10).
- The road traffic is released in clock-gated chunks since dev11 (about 2 s of foresight at most);
  a purpose-built real-time script still crosses (see dev11).

## Qualification

See VALIDATION.txt (dev18): 331/331 as root and as a non-root user holding an ambient capability; earlier: dev17 322/322, dev16 320/320, dev15 302/302, dev14 299/299, dev13 282/282, dev12 259/259, dev11 255/255, dev10 229/229, dev9 205/205, dev8 181/181, dev7 161/161, dev6 153/153, dev5 151/151, dev4 130/130, dev3 111/111, dev2 99/99, dev1 94/94 (the repo's prebuilt Foreign Runtime, Autobuild layout),
39/39 with the jail removed (fail-closed path), HTTPS end to end 0 failures (human, LLM and
work-order lanes), human page driven in a headless browser, Boston Crab pitfall lint clean on 8
files. The interpreter was ooRexx 5.3.0 built from GitHub master; it was not run on r13196 or
r13762.

## Findings for other owners

- ooRexx (GitHub master, 14 Dec 2026): `.stream~new("/dev/urandom")~open("read")` answers
  `ERROR:2 No such file or directory`, but `charin` on the same stream then reads correctly.
  CaptchaEntropy proves the source by reading from it instead.
- oorexx_https_server v0.4.4: `dispatchRouteSafe` logs `route exception …: a Directory` (the
  condition object's default string), so the route's actual error text is lost. Logging
  `condition('O')['MESSAGE']` (or ERRORTEXT) would name it.
