# oorexx_text_extender v0.1-dev1

Text search beside a table, after IBM's DB2 Text Extender, in ooRexx.

1. Architecture: Tom Dyer.
2. Code: Claude (Opus 5.6), 27 December 2026.
3. This text: Claude (Opus 5.6).

Clean room: what it does follows IBM's public manual (*Text Extender Administration and Programming*, SH12-6720). The code, messages and file formats are our own. Dictionary: Open English WordNet 2025, CC BY 4.0 (https://en-word.net).

## Use

In SQL, with `nosqlserver_v0.94-dev1` or later, plain or with its Db2 personality:

```rexx
tx = .TextExtender~new
tx~enableDatabase(.SQLFunctionRegistry)          -- SQL knows the functions
tx~enableTextColumn(sql, 'sample', 'note')       -- the texts are read and indexed
r = sql~execute("SELECT id, RANK(note, '""mouse""') AS r FROM sample WHERE CONTAINS(note, '""mouse""') = 1 ORDER BY r DESC")
```

Over a folder of files, with no database:

    rexx txsearch.rex /home/me/notes 'IS ABOUT "how to install a printer"'

`src` must be on REXX_PATH.

## SQL functions

Each also answers to `DB2TX.` before its name.

| Function | Gives |
|---|---|
| `CONTAINS(column, argument)` | 1 or 0 |
| `NO_OF_MATCHES(column, argument)` | how many places |
| `RANK(column, argument)` | 0 to 1: how often, for a text of that length, a rare word weighing more. `RANK() OVER` is still SQL's |
| `REFINE(argument, argument)` | both arguments as one |
| `HIGHLIGHT(column, argument [, before, after])` | the text with what matched marked. Ours |

## Search arguments

| Argument | Finds |
|---|---|
| `"mouse"` | mouse, Mouse, mice |
| `PRECISE FORM OF "Mice"` | only Mice |
| `"hard disk"` | the words side by side, also `hard-disk` |
| `"a" & "b"`, `"a" \| "b"`, `("a", "b")`, `"a" & NOT "b"` | both, either, either, without. `&` binds first. `!` is `\|` |
| `"a" IN SAME SENTENCE AS "b" AND "c"` | also `IN SAME PARAGRAPH AS` |
| `"comp%"`, `"_LOB"`, `"100!%" ESCAPE "!"` | masks |
| `SYNONYM FORM OF "volume"` | also book |
| `FUZZY FORM OF 2 "compress"` | also conpress. 1 is loose, 5 is tight |
| `SOUNDS LIKE "Meyer"` | also Mayer and Maier |
| `THESAURUS "wordnet" COUNT "9" EXPAND "NT" TERM OF "animal"` | every kind of animal. `NT` kinds, `BT` what it is a kind of, `SYN` |
| `THESAURUS "mine" EXPAND "RT" TERM OF "library"` | your own terms: `tx~addThesaurus('mine', file)`, lines `term \| relation \| term` |
| `IS ABOUT "disk drives that fail"` | texts with at least half the weight of its words, in any order |
| `SAID "the dog chased the cat"` | what is said, whatever the words. Ours |

`RESULT LIMIT n` at the front limits `searchResult`.

## SAID

Boston Crab (`oorexx_slam_bostoncrab`) reads the texts and the search sentence. `SAID "the dog chased the cat"` finds "The cat was chased by a dog". It does not find "The cat chased the dog", "The dog did not chase the cat", "Did the dog chase the cat?" or "Tom said that the dog chased the cat". `SAID "an animal chased the cat"` finds mice and dogs.

It answers only from sentences Boston Crab can read: 302 of 700 sentences of everyday web text (v0.88, on sentences it was developed with). A sentence it cannot read is no answer, never a guess. So use words for what must not be missed, and SAID to sharpen. `.TextSaid~reading~coverage(index)` says how many sentences of an index were read. Boston Crab must be on REXX_PATH with a compiled vocabulary, or `TEXT_EXTENDER_BOSTON` must name that folder. Without it only SAID is refused.

## Where it differs from IBM's, on purpose

- **One index, not three.** Every word is kept as written, in plain letters, and as its base form. So `PRECISE FORM OF` works on a linguistic index, where IBM ignores it, and a column needs one index. `enableTextColumn(..., 'PRECISE')` only changes what a search word means when it says nothing.
- **A changed row is answered from what it says now.** IBM's index is behind until it is updated. Here a text is known by itself. One the index does not have is read when it is asked for. `updateIndex` brings new texts into the word weights that `RANK` uses, and makes them quick.
- **No handle column.** The functions take the text column.
- **Fuzzy search needs the same first letter.** The manual's rule says the first three, but its own example finds "conpress" for "compress", which has two. We follow the example.
- **Stop words are kept**, so a phrase with "the" in it is matched exactly. `IS ABOUT` leaves them out.
- **A word with two base forms has both**: "leaves" is leaf and leave.

## Not here yet

- The index is in memory and made again at each start: about 100 KB of text a second here, in a small virtual machine. Saving it is next.
- SQL calls the functions row by row. The search itself is done once and kept, so each row is only a look-up. An index path in the planner would skip the scan.
- English only. A language is a folder of five text files (`dict/en`), so another one is data, not code.
- Splitting compound words (German), sections of XML and HTML documents, BOUND (Korean), and "decompression" as a form of "compress". Asking for a section or another language is refused with the reason.

## Files

- `src/TextIndex.cls`: dictionary, scanner, index. `src/TextArgument.cls`: the search language. `src/TextExtender.cls`: columns, SQL functions, thesauri. `src/TextSaid.cls`: SAID. `src/TextPart.cls`: what every class answers.
- `dict/en`: 135,337 entries (a word as one part of speech), 4,457 irregular forms, 107,519 meanings, made by `tools/build_dictionary.rex`.
- `tests/cases.txt`: a line for each kind of search, with the rows it must find. Add to it.

## Tests

- `words`: 64 checks of base forms, scanning, likeness, sounds, masks and the index.
- `search`: 48 search arguments and 15 statements through SQL, twice: plain, and with the Db2 personality.
