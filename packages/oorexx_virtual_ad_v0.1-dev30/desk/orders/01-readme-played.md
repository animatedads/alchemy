# Order 1: the README is played (dev27)

**Why:** the README has about 70 command lines. Nobody types them. If one of them stopped working, nobody would know. You also learn the whole package this way.

**Kit:** `README.md`, `tests/test_deleg.rex` (as a pattern), the models in `models/`.

## Do this

1. Look at the lines: `grep -n '^    [A-Z0-9]*: ' README.md`. Each is `MACHINE: command`, indented by four blanks.
2. Write `tests/test_readme.rex`. Its first lines are those of `tests/test_deleg.rex`, and its `::requires` too. It gets MODEL and FOLDER like the others.
   - It reads `README.md` (the folder of the model, then `/../README.md`), and keeps the heading (`### ...`) above each line.
   - A table in the test says which model belongs to which heading. Make it as an Array of texts `"MODEL | first words of the heading"`. Find the model by the machines in the lines and by the text of the section. For example: "Two controllers as a pair" is `adpair`, "A read-only controller in a branch" is `adbranch`, "A SQL Server for the people" is `adsql`, ".NET programs that open" is `adsqlnet`, "Passing a login on" is `adsql`, "Several domains in one forest" is `adforest`, "Two domains and a trust" is `adtrust`. A heading that is not in the table: `ad`.
   - For each heading: one new cage, `.SteelCage~fromFile(folder"MODEL.cage", root"/NUMBER")`. All lines of the section are typed in their order with `c~do(line)`.
   - A line that contains `...` or a word in capitals that stands for something (`WORD`, `NAME`, `OLD`, `NEW`) is counted as "not typed".
3. When is a line right? The answer must contain none of these: `not modelled here`, `is not recognized`, `is not known here`, `There is no `, `Cannot bind parameter`, `A parameter cannot be found`. Write one `t~is` per line, with the line itself as the name of the check.
4. Some lines fail for a good reason: a person must be signed on first, or the section shows a refusal. For those make a second table: `"beginning of the line | what must be typed before it"`, or `"beginning of the line | EXPECT | the words that must come"`. Give the reason in a remark beside each entry.
5. If a line of the README is really wrong: repair the README, not the test. If the program is wrong: repair the program if it is small (under 20 lines); if not, write it under "Found by order 1" in `desk/orders/08-hand-back.md`.
6. The test counts: typed, not typed. The last check is: at least 50 lines were typed.

## Line for run_tests.sh, before the line of test_dotnet

    $SEAL rexx "$AD_HOME/tests/test_readme.rex" "$AD_HOME/models/ad.cage" "$T"

## Planted faults (put them in /home/claude/desk/f27.txt)

The form of a fault file is in `desk/orders/FAULTS.txt`. Plant three:
1. in `src/AdCmdlets.cls`: the word `"identity newname targetpath server"` becomes `"identity server"`
2. in `src/AdDiag.cls`: `when exe = "nltest" then` becomes `when exe = "nltost" then`
3. in `README.md`: one command name with a typing error

## Finished when

The test passes, the three faults are caught, README section "Tests" names the new test, version dev27 has its PASS and its sphere.
No new article; name the test in no article.
