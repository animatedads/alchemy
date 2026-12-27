# Terminal Machine graphics — candidate25

The historical candidate18 and candidate23-gddm1 scopes below are superseded
where noted by the candidate24 section.

Architecture: Tom Dyer. Native ooRexx implementation; no Python/C runtime
graphics dependency. This is the first executable slice, not completed GDDM
or 5292 emulation. Both graphics consumers remain separate from the generic
character/field model and do not create terminal control authority.

## IBM 3270 programmed symbols (GDDM path)

`DataStream3270~applyHostRecord` accepts WSF 06 Load Programmed Symbols in a
restricted extended, uncompressed type-3 format, with explicit dimensions
1–16 and one plane. Six physical stores were chosen for this initial slice.
LCID-to-store mapping and clear/reload are retained. Existing SA and SFE
character-set attributes select the symbol. `programmedGlyphAt(address)`
returns a detached [width,height,row-major bit string] or .nil; field
attribute positions and NONDISPLAY fields never produce glyphs.
`programmedSymbolsPBM(cellWidth,cellHeight)` returns a TerminalResult
containing a diagnostic plain PBM of the symbol plane only. It does not
draw ordinary text or apply color/highlight/skip-suppression.

No Character Sets Query Reply is advertised for the programmed symbols
yet; this prevents a live host selecting incomplete capabilities. Further
work: basic and extended type 1, compression types 2/4/6, multi-plane
symbols, 3270 object control/data/picture (0F11/0F0F/0F10), graphics
partitions, vector drawing and input, lifecycle and actual host qualification.
The full 3179-G device-specific graphics order and query formats must be
verified, rather than treating an AFP GOCA stream as an identical protocol.

## IBM 5250 graphics (5292 Model 2) — initial candidate18 scope

`DataStream5250Machine~consumeGraphicsBlock(bytes)` accepts an explicitly
identified, complete native 5292 graphics payload, starting FF and ending 95.
It does not guess whether an ordinary WTD contains graphics. The actual
480 x 288 indexed pixel plane has lower-left origin; `graphicsRaster`
returns a detached string of index bytes, `graphicsVisible` returns display
state, `graphicsPPM` returns an RGB P6 with top row first.

Supported: 93/94 display visibility, 95 end, B0 color, B3 replace/OR/XOR,
B4 palette, A3 background, A0 solid polyline, A1 scanline. Color table
starts at the documented eight colors. The line rasterizer is Bresenham,
not verified pixel-for-pixel against IBM hardware. Orders not implemented
are rejected, with whole-block rollback (including palette and visibility).
PPM is a diagnostic rendering, not text/graphics compositing.

Remaining: normal WTD integration for a negotiated 5292 profile, graphics
pacing and AID, FF FF reset, 90/91 block continuation, fill polygons,
markers, styles/weights, shield areas, read orders, and keyboard inhibit,
snapshot/checkpoint/broker and renderer integration. Existing 3179-2
query remains unchanged and advertises no graphics. Do not send live host
graphics until lifecycle, pacing and query qualification pass.

## References

- IBM GA23-0059-07, 3270 Data Stream Programmer's Reference (June 1992),
  §5.13, §5.36–5.38:
  https://www.bitsavers.org/pdf/ibm/3174/GA23-0059-07_3270_Data_Stream_Programmers_Reference_199206.pdf
- IBM SA21-9247-6, IBM 5250 Information Display System Functions Reference
  Manual (March 1987), §2, graphics:
  https://bitsavers.trailing-edge.com/pdf/ibm/5250_5251/SA21-9247-6_IBM_5250_Information_Display_System_Functions_Reference_Manual_198703.pdf
- RFC 1205, TN5250 interface and terminal types:
  https://www.rfc-editor.org/rfc/rfc1205
- IBM SC33-0324-0, GDDM Performance Guide, discussion of 3179-G versus
  programmed-symbol display devices and graphics segment handling:
  https://bitsavers.org/pdf/ibm/370/GDDM/SC33-0324-0_GDDM_Performance_Guide_Sep1986.pdf

Run tests/test_terminal_graphics.rex with normal Terminal Machine REXX_PATH.
The estate regression runner now includes the fixture. See qualification
for the actual local witness and unqualified boundaries.

## Candidate23-gddm1: TK5 GDDM screen replay

This is rebased onto the independently published candidate23 estate baseline
(broker short-read/write fixes, s3270 evidence and estate-grid gate retained). The earlier
Library candidate18 graphics branch is folded into this candidate.

Native 3270 WSF 0F10 accepts partition zero, first-and-last immediate mode,
graphics object type, and complete visible/no-prolog new segment 70/0C
headers with 7468 properties and zero predecessor name. The decoder
implements 21 set current position, 81/C1 line, 0A color, 0C mix (overpaint
and XOR), and 91/92/93 XOR bitmap planes (one scanline per 92 order). It
rejects all other orders or segment properties, malformed lengths, partial
image order sequences and off-screen coordinates without committing the
picture. 03 Erase/Reset default clears the text and vector planes. The
candidate23-gddm1 canvas historically used 10x20 pels per cell (800x480 for 80x24); candidate25 supersedes this geometry;
coordinates are signed halfwords, relative to center, positive Y upward.
Pixel accessor uses top-left zero-origin coordinates. The rasterizer is a
diagnostic, not yet a hardware timing/exact raster oracle.

Programmed symbols now accept basic/extended type-1 9x16 format in addition
to candidate18's explicit type-3 subset. Corrected physical RWS IDs to
02–07 (PSA–PSF); compressed data, triple-plane PS and hardware-style
paint persistence across symbol-store reload are not yet implemented.

From the package with the normal Terminal Machine dependencies on REXX_PATH:
```sh
rexx tools/gddm_screen_replay.rex examples/gddm_vector_screen.hex screen.ppm symbols.pbm text.txt
```

Replace the sample input with Muse's actual outbound host data, one
unescaped record as hex per line, no Telnet IAC/EOR or TN3270E headers.
The replay fails nonzero at the first unsupported record and prints its
structured error. The sample renders a synthetic multicolour chart, not
a capture of TK5 GDDM. Each result is a detached plane: RGB vector/bitmap
PPM, monochrome programmed-symbol PBM, and optional masked text. Keep
host graphics output private; graphics itself can encode sensitive data.

The same native decoder is exercised through TN3270Wire with IAC/EOR
handling. Actual live host device type/graphics query negotiation,
0F0F/0F11, object spanning, retained segments, polygon/arc/marker/text
drawing, combined UI composition, and live TK5 qualification remain open.
Muse's exact stream and expected pixel evidence have been requested via
Rasen Falcon. Until that evidence arrives, do not claim complete GDDM.

Display picture header, bitmap orders, type-1 symbol layout and RWS
identifiers were cross-checked against Greg Price's technical discussion,
https://www.prycroft6.com.au/misc/3270grfx.html .
Line order format cross-checked against S544-5498-01 GOCA reference;
only overlapping documented orders implemented, not a blanket AFP
GOCA compatibility claim.

## Candidate24: shared 5292 decoder and transport boundary

Architecture: Tom Dyer. Display5292/Pen5292/Station5292 originating code:
Claude (Opus 5.6), accepted screen-designer dev6, GitHub blob
43e817ce30ef8bcd5fc3f8150509b34b14594957. Terminal Machine integration:
ChatGPT. REQ-00015907 and REQ-00015909 supplied the independent review.

There is one raster implementation, `Display5292` in src/Graphics5292.cls.
The existing `Graphics5292` class delegates to this decoder, preserving
the TerminalResult, pixel, RGB PPM, raw indexed raster and visibility
surface. Copy mutable collections before consuming each block; on a hard
error roll back its pixel/palette/visibility changes and end graphics mode
(the last successful block remains committed). Graphic G5 is a soft
partial marker outcome. The raw AID code is detached evidence, not an
encoded TN5250 AID. The legacy explicitly-separated replay permits short
unpadded blocks for backwards compatibility; strict WTD entry requires
11–256 bytes. X40 padding is accepted only to complete a short block to
11; non-padding trailing data and missing terminators are rejected.

Dev6 adds polygon fill, shields, markers, styles, offsets, line weights,
background under current style/mix, multi-block variable orders, 90/91,
96 quiet and FFFF reset. Shared inclusive slope tie rule; XOR corners
drawn once per polyline (not an IBM hardware oracle). Claude reports
1,500 independently compared hatch pictures without pixel differences;
not rerun here, and not a hardware qualification.

`DataStream5250Machine~consumeGraphicsWrite(bytes,"IBM-5292-2")` accepts
a detached whole WTD (0411, two control bytes, graphics block) and refuses
text writes or incompatible profiles. It does not yet process WTD control
characters or route a normal TN5250 record into graphics; raw pacing
codes are returned, not sent on wire. Live device query, AID mapping,
keyboard inhibit, text/graphics composition, retained snapshots/journal,
and full host validation are open. The shared reader retains dev6 clip
and style decisions where not specified by the IBM manual.

WCC reset-MDT corrected to X01 and a Write without SBA starts at current
cursor, as reported in REQ-00015901. Alternate geometry and multi-plane
3270 PS remain open. No change to live capability advertisement.


## Candidate25 — corrected IBM 3270 graphics geometry

The 3179-G/3192-G physical picture is 720 x 384 pels in both 80x24
(9x16 character cells) and 80x32 (9x12). These dimensions follow the
IBM 185-076 and 187-028 announcement references reported in Falcon
REQ-00015937. The usable-area reply and immediate-picture raster agree.
Signed logical coordinates cover x=-360..359 and y=-192..191, with
raster indices (x+360, 191-y). Other character dimensions retain their
previous diagnostic 10x20 immediate-picture geometry; this is not a
claim of additional IBM hardware profiles. The default programmed-symbol
PBM now has 720x384 in both 80-column modes; 9x16 type-1 definitions
are drawn using their first twelve rows in 80x32. Explicit diagnostic
cell dimensions remain selectable. The shared 5292 reader remains
480x288 and unchanged. No additional host graphics capabilities are
advertised. TK5 live validation is still pending on this revision.


## Candidate27 — AlchemyOS4 5292 graphics transport

The existing IBM-5292-2 (480 x 288 pels) profile can explicitly opt into
the AlchemyOS4 dev7 TN5250 graphics contract. Default mode NONE remains
text-only on the live wire, and IBM-3477-FC/FG remain 27 x 132 text
profiles. AlchemyOS4 mode advertises the graphics capability and accepts
PUT_GET containing a graphics WTD plus read suffix 04520000. Automatic
pacing responses carry cursor 01 01 and the corresponding graphics key
38/39/3A/3C, independently of operator AIDs. Quiet blocks are rejected
before mutation; ordinary field input is inhibited during graphics
presentation; active graphics SAVE/RESTORE is refused. This mapping is
the published AlchemyOS4 contract, not a qualified IBM 5292 controller
wire protocol.

ooRexx runtime and live-session examples:

```rexx
rt = .TN5250RuntimeSession~new("GFX","IBM-5292-2","",64,.nil,"ADVANCE","ALCHEMYOS4")
transport = .TcpTerminalTransport~new("127.0.0.1",2323)
live = .TN5250LiveSession~new("GFX","127.0.0.1",2323,"IBM-5292-2","","ADVANCE",transport,.nil,.nil,"ALCHEMYOS4")
```

Use ~graphicsSnapshot to read detached visibility, continuation,
dimensions, generation, raw palette-index raster (bottom-up) and PPM
(top-down). The terminal renderer can use the snapshot without owning
or modifying the decoder. The example port must match the host.

The GDDM dev9 GSLW 2 filled-bar corner is reproduced without a socket.
The renderer now unions the orthogonal double-weight joint as a 2x2
mask, once per polyline including XOR. This join convention is an
implementation decision; IBM hardware evidence remains outstanding.
No actual AlchemyOS4 host connection was exercised in this candidate's
local regression. TK5 and estate qualification remain separate.
