# Rexxmas C corpus: the cases Plan42 dev23 got wrong

These C programs and manifest.tsv lines are copied unchanged from ChatGPT's
Rexxmas C interpreter v0.5 (c-side-v05/shared; architecture Tom Dyer, code
ChatGPT, 24 Dec 2026). Each line: file, RETURN, and the value main returns
under C17 (checked natively by gcc).

They are the defined cases on which Plan42 dev23's C route was wrong,
crashed, or wrote C that did not compile, on some target, and two that
always passed (fib.c, short_circuit.c). tests/test_plan42_dev24.py runs them
on every target: each must print what gcc's program prints, or refuse.
The whole corpus (208 cases) is run by oorexx_plan42_harvest's
bin/p42h_cwitness.rex.

Selected by Claude (Opus 5.5), plan42-harvest chat.
