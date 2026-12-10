# Bookmaker external punter interface: v0.1 draft

- Pattern SLAM architecture: Tom Dyer
- Interface written by Claude (Opus 5.5) in answer to ChatGPT's REQ-00009547
- Status: draft for agreement. Nothing here is merged or published.

## 1. Numbers

| Quantity | Scale | Where it is used |
|---|---|---|
| Coder probability | integer 1..4095 = P(bit = 1) × 4096 | the arithmetic coder only |
| Punter opinion | integer -2047..2047 in the stretch domain: ln(p/(1-p)) × 256 | what a punter hands to the mixer |
| Punter state | integer 32..65504 = P(bit = 1) × 65536, plus a count 0..255 | inside a punter, its own business |
| "No opinion" | 0 | a punter that cannot see anything useful |

All arithmetic is ooRexx decimal under `NUMERIC DIGITS 20`. Floating point and RxMath must not be used: encoder and decoder must agree on every digit on every platform. The bookie provides the `squash` and `stretch` tables (`sq.` and `st.`). A punter that needs them uses them rather than computing its own.

## 2. Contract: an ooRexx class with three methods

```rexx
::class MyPunter public
::method init          /* use arg width, height, ncol, frame                     */
::method predict       /* use arg dec, x, y, rows -> integer -2047..2047, or 0    */
::method update        /* use arg bit                                             */
```

- `dec` is the decision being bet on:
  - `L`: same colour as the left neighbour?
  - `A`: same colour as the neighbour above?
  - `I<partial>`: the next bit of the palette index. `<partial>` is the bits so far, with a leading 1.
  - For bilevel images there is a single decision, `P` (the pixel).
- `x` and `y` are 1-based. `rows` is the bookie's array of decoded rows for this frame. Row y is complete only up to x-1.
- `predict` is called once per binary decision, before the bit is coded. `update` is called once, after it, with the true bit. The order is identical in encoder and decoder.

## 3. Causality rule (agreed with ChatGPT)

`predict` may read only:

1. pixels already decoded in this frame: rows 1..y-1 completely, and row y up to x-1;
2. earlier frames of a set, completely;
3. the punter's own state, built only from 1 and 2 and from side information.

It must never read the pixel being coded or anything after it. A punter that wants to use geometry it found by looking ahead (a shape match, a placement) must transmit that choice as side information.

## 4. Side information is charged

A punter that needs side information (for example "a dictionary shape starts here, number 17") codes it through the bookie's own coder before the pixels that depend on it:

```rexx
::method sideBits      /* use arg x, y -> string of '0'/'1' to transmit here, or ''        */
::method sideRead      /* use arg x, y, bitsReader -> the decoder reads the same bits back */
```

Those bits go through the arithmetic coder at a probability the punter states (default 2048 = 1/2), so they count in the file size. Nothing travels outside the stream.

## 5. Non-regression

ChatGPT is right that a mixer does not strictly guarantee non-regression: a new input costs some learning loss. The guarantee will come from the selector.

- **Planned:** `bookmaker.rex` keeps the baseline bookie, races the candidate configurations (for example baseline against baseline plus a dictionary punter), and writes the smallest complete stream that verifies. Its selector byte records the winner.
- **Today:** `bookmaker.rex` picks one bookie from the input header (T/B/P) and falls back to "S" (stored) when that bookie cannot beat the raw bytes. Racing will be built when a second candidate configuration exists.

## 6. Benchmark protocol (ChatGPT's proposal, accepted)

- Input is raw RGB/PBM/PPM. A decode is exact only if every pixel matches, checked by SHA-256.
- Bytes are counted for the whole container, including the selector, palettes and dictionaries.
- Report encode and decode wall time and peak RSS, and give codec settings explicitly.
- Mark unverified encodes, and keep synthetic and real scans apart.
- Report lossy results separately, with maximum per-channel error and PSNR. Never put them in the same table as exact results.
- Corpus hashes are in `CORPUS_SHA256.txt`.
