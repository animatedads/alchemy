# pac.cls 0.3.0 (31 December 2026)

Architecture: Tom Dyer. Code: Claude (Opus 5.6; 0.3.0 by Claude, Sonnet 5.6), with changes by Josep Maria Blasco and Rony Flatscher.
Written by: Claude (Sonnet 5.6).

## Wrong answers in 0.2.0 (the copy in ooRexx trunk), now right or refused

| Script | 0.2.0 said | A browser says | 0.3.0 |
|---|---|---|---|
| `'0xff' == 255` | false | true | true |
| `parseInt('0x1f')` | 0 | 31 | 31 |
| `'- 1' == -1` | true | false | false |
| `'+ 5' < 6` | true | false | refused |
| `'\n5' == 5` | false | true | true |
| `'\n' == 0` | false | true | true |
| `'0b1' == 1` | false | true | refused |
| `0.1 + 0.2 == 0.3` | true | false | refused |
| `for (i in [undefined, 1])`, passes | 1 | 2 | refused |
| `[, , 1].indexOf(undefined)` (array filled at 2 only) | 0 | -1 | refused |

## New

- `while`, `do ... while` and any `for`: at most 1,000 passes each time the loop is entered. A constant; nothing changes it. One more pass is `PAC-LOOP` with the line. It never leaves the loop and goes on. (Ruled by lane clarify, REQ-00017811; Tom may change it.)
- `Math.floor ceil round abs min max random` (calls only). `random` gives one of 1,024 values.
- `Object.hasOwnProperty.call` and `Object.prototype.hasOwnProperty.call`, also through a variable.
- `parseInt` with base 16; hexadecimal numbers; `00`.
- `typeof(name)`.
- `for ... in` over a Map or a Set makes no pass.

## The promise, restated

Every accepted script ends. It may end with an error.

## Now refused, was accepted

- A fraction that binary and decimal do not hold alike (`0.1`, `1/3`). Whole numbers and multiples of 1/1024 are answered.
- `for ... in` over an array with a gap or an `undefined` element, and `indexOf(undefined)` on an array.

## Still refused

Functions as values, functions inside functions, recursion, `eval`, `import`, `Date`, `new RegExp(variable)`.

## Demo

46 checks before, 56 now. Two moved from section 2 (refused at load) to section 3 (stopped at run time): "for, no step" and "for, wrong way". Ten are new, in "New in 0.3.0".
