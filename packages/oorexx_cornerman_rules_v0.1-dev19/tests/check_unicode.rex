/* check_unicode.rex -- SE02 of tests/expected.txt: form C in ooRexx against Python's unicodedata, for each code point with
 *  a decomposition or a class (alone, after a letter, before a mark) and for random strings. Without python3 only the fixed ones.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-24. */
parse arg n seed .; if n == "" then n = 3000; if seed == "" then seed = 18; bad = 0
do x over .array~of("436166 65CC81=436166C3A9", "E1849261E18592=E1849261E18592", "E18492E185A1E186AB=ED959C", "E284AB=C385", "61CC96CC81=C3A1CC96", "FF41=FF41", "61=61", "E0A4A8E0A4BC=E0A4A9", "E0A595=E0A595", "E0A598=E0A495E0A4BC", "EFAC81=EFAC81", "C384=C384")
  parse var x a "=" b; if .RulesText~nfc(a~changeStr(" ", "")~x2c)~c2x \== b then do; bad = bad + 1; say "FIXED" x .RulesText~nfc(a~changeStr(" ", "")~x2c)~c2x; end; end
if .RulesText~clean('"\u0065\u0301 \\u0065 \ud83d\ude00 \ud83d \u0022"') \== '"' || "C3A9"x || ' \\u0065 ' || "F09F9880"x || ' \ud83d \u0022"' then do; bad = bad + 1; say "ESCAPES" .RulesText~clean('"\u0065\u0301 \\u0065 \ud83d\ude00 \ud83d \u0022"'); end
do x over .array~of('{"a":1,"b":{"a":2}}|', '{"a":1,"a":2}|a', '[{"a":1},{"a":2}]|', '{"x":[{"b":1,"b":2}]}|b', '{"a":"a\"b","c":{}}|', '{"a\"":1,"a\"":2}|a"', '{"a":"{\"b\":1,\"b\":2}"}|', '{"n":1,"\u006e":2}|n', '{"é":1,"é":2}|é', '{"":1,"x":2}|'); parse var x j "|" w; g = .RulesText~twice(.RulesText~clean(j)); if g \== w then do; bad = bad + 1; say "TWICE" j "gave" g; end; end
address system "python3 -c 'import unicodedata; print(unicodedata.unidata_version)'" with output stem v. error stem e.
if rc \= 0 then do; say "SKIP python3 is not here"; say word("PASS FAIL", 1 + (bad > 0)) "SE02 fixed cases only"; exit bad > 0; end
f = "/tmp/unicode" || SysQueryProcess("PID")
prog = .array~of("import unicodedata as u,random,sys", "random.seed("seed")", "m=[c for c in range(0x110000) if not 0xD800<=c<0xE000 and (u.decomposition(chr(c)) or u.combining(chr(c)))and u.category(chr(c))!='Cn']", "L=[]", "for c in m: L+=[chr(c),'a'+chr(c),chr(c)+chr(0x301)]", "p=m+list(range(0x1100,0x1200))+list(range(0xAC00,0xAC00+600))+list(range(97,123))*20+[0x300,0x301,0x327,0x323,0x338]*60", "for i in range("n"): L.append(''.join(chr(random.choice(p)) for _ in range(random.randint(1,9))))", "w=open(sys.argv[1],'w')", "for s in L: w.write(s.encode().hex().upper()+' '+u.normalize('NFC',s).encode().hex().upper()+'\n')")
s = .stream~new(f".py"); s~open("write replace"); do l over prog; s~lineOut(l); end; s~close; address system "python3 -I" f".py" f".txt"
s = .stream~new(f".txt"); k = 0; do while s~lines > 0; parse value s~lineIn with a b; k = k + 1; g = .RulesText~nfc(a~x2c)~c2x; if g \== b then do; bad = bad + 1; if bad < 6 then say "DIFFERS" a "should be" b "is" g; end; end; s~close
address system "rm -f" f".py" f".txt"; say word("PASS FAIL", 1 + (bad > 0)) "SE02" k "strings, Unicode of python" v.1 || "," bad "different"; exit bad > 0
::requires "RulesText.cls"
