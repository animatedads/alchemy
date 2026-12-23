# Changes

## v0.3, 23 December 2026. Code: Claude (Opus 5.6). Architecture: Tom Dyer.

Found with a third Gemini text, "how do I get the cotter pin out?", supplied by Tom Dyer.

- New finding TOOLS: a tool that a step uses but the list of tools does not have (the hammer), or a listed tool that no
  step uses. Only when the text has such a list. "A punch or screwdriver" is satisfied by one of the two.
- New questions: gently, slightly, snugly, firmly (in a command only), as needed.
- "... of the pin and tap gently with a hammer" is divided.
- Corrected: "c.g. range" was cut at the full stop; "carefully cut and remove it" was divided; "to determine they are"
  became "to find they are"; a purpose at the end of a "when" clause was moved with the clause; "is by means of".

## v0.2, 23 December 2026. Code: Claude (Fable 5.2). Architecture: Tom Dyer.

Found by running v0.1 on real maintenance text (FAA AC 43.13-1B) and on two procedures written by Gemini.

- v0.1 stopped with a program fault on one FAA sentence ("for conducting a penetrant inspection"). Corrected. A fault
  in one sentence now leaves that sentence as it was, reports FAULT, and the rest of the document is still done.
- Wrong base words: "routed" gave "rout", "swaging" gave "swag". Corrected.
- Semicolons are divided only between two full sentences. v0.1 made fragments such as "And special rivets, which ...".
- "then the maker must be contacted" keeps "then" in front. Capitals after a rewrite are corrected.
- Not turned into a command: "must be approved, certified, designed ..." (the reader does not do it), "must be referred to".
- Taken out of the plain-word list because the meaning can change: ascertain to find, a number of to some,
  terminate to stop, transmit to send, "is capable of" to "can do". "obtained" is no longer "got".
- New: a step title before a colon is left alone; "1.Remove" and "pin:Protect" get their space (FORM).
- New: "To do X, do A, do B, and do C" becomes steps. After "if" or "when" the steps are not divided.
- New: a long dash before a command becomes a full stop (DASH).
- New: "make sure it is" becomes "make sure that it is" (GR-1). "Use the pliers to pull the pin" becomes
  "Pull the pin with the pliers" (GR-2).
- New hint 9.3: a verb with up, off, out or down. New questions: "if needed", "if required".
- Title lines and line breaks after a full sentence are kept.

## v0.1, 22 December 2026. Code: Claude (Opus 5.6). Architecture: Tom Dyer.

First version.
