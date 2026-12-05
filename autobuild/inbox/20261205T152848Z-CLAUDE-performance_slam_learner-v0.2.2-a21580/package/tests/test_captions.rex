/* test_captions.rex - caption words reach PocketSphinx as words.
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5).  4 Dec 2026.
 * Regression for Tom's run of 4 Dec 2026: captions with numbers ("11
 * years") stopped PHONES with "Argument 'word' has incorrect type
 * (expected str, got int)": the bridge passes a numeric-looking Rexx
 * string as a Python int.  Numbers are now spoken as words and every
 * word is boxed as str; possessives of known words are added.
 *
 * Run from the package root:  rexx tests/test_captions.rex
 */
signal on syntax name failed
fails = 0
fails += check(.VttReader~normalise("I've lived in England for 11 years today."), "i've lived in england for eleven years today")
fails += check(.VttReader~normalise("Cheers to 31"), "cheers to thirty one")
fails += check(.VttReader~normalise("since 1998, 2019 and 2003"), "since nineteen ninety eight twenty nineteen and two thousand and three")
fails += check(.VttReader~normalise("the 1st, 22nd and 100th"), "the first twenty second and one hundredth")
fails += check(.VttReader~normalise("4k at 50% & a"), "four k at fifty percent and a")
fails += check(.VttReader~normalise("I 7 x"), "i seven x")
ps = .py~import("pocketsphinx")
d = ps~Decoder~new(.py~kw("loglevel", "FATAL"))
a = .PhoneAligner~new(.nil)
fails += check(a~inDictionary(d, "you've been here eleven years"), 1)
fails += check(a~inDictionary(d, "the accent's fine"), 1)
fails += check(a~inDictionary(d, "flexispotx"), 0)
say fails "failure(s)"
exit fails > 0
failed:
  co = condition("O")
  say "test_captions: SYNTAX rc=" || rc "line" sigl co["MESSAGE"]
  exit 1
check: procedure
  use arg got, want
  if got == want then do
    say "PASS" want
    return 0
  end
  say "FAIL got '" || got || "' want '" || want || "'"
  return 1
::requires "LearnerExtract.cls"
