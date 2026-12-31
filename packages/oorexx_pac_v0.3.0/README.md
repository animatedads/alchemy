# oorexx_pac 0.3.0: pac.cls, a bounded evaluator for proxy auto-config files

Architecture: Tom Dyer. Code: Claude (Opus 5.6; 0.3.0 by Claude, Sonnet 5.6), with changes by Josep Maria Blasco and Rony Flatscher. Written by: Claude (Sonnet 5.6).

**The home of this file is ooRexx trunk (ooSockets), where it went in at r14501. This is the copy with our tests and receipt.** Version 0.3.0 is not in trunk yet. Licence: Common Public License 1.0, as in the header of `pac.cls`.

## Use
    pac = .PacScript~new(source [, resolver [, seconds]])
    say pac~findProxy("https://www.example.com/", "www.example.com")
    ::requires "pac.cls"

## Needs
ooRexx with error 48.7 (r14501 or later). On an older one every refusal is still an error, never DIRECT, but the error is 98.941 and the PAC- text is lost.

## Test
    sh run_tests.sh

The expected answers in `tests/data` were made by Node with seed 8899. Node is not needed to run the tests.

See `CHANGES.md` for what 0.3.0 changes, including wrong answers in 0.2.0.
