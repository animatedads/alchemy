/* As400Crypto.cls - Cryptographic Support/400: the host master key, the cross-domain key table, ciphers, message authentication, PINs.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), after IBM's manual SC41-3342-00 (September 1994), which Tom supplied.  Numbers in brackets are its pages.
 * This is the machine of 1994 as it was, with DES of one length.  It protects nothing today.
 * The manual does not say how the three variants of the master key are made.  Its list of weak keys (3-5) does: each value there is one of the four
 * weak keys of DES with every byte changed by 88, 22 or 44.  So those are the variants for *SND, *RCV and *PIN; their order is that of the table on 3-3
 * and of IBM's older key managers.  Three values are misprinted in that list; here the list is calculated.
 * Bytes here are those of the machine: EBCDIC where they are text. */
::requires "As400Core.cls"
::requires "As400Objects.cls"
::requires "As400Database.cls"
::requires "As400Form.cls"
::requires "As400Des.cls"
::options digits 40

::class As400Cryptography public inherit As400Module
::constant USES "*SND *RCV *PIN"
::method init
  expose system variants
  use strict arg system
  variants = .directory~new; variants["*SND"] = copies("88"x, 8); variants["*RCV"] = copies("22"x, 8); variants["*PIN"] = copies("44"x, 8)
/* ---- the master key: the only one that is not encrypted (3-2).  On the machine it lay below the Machine Interface; here it is a file of its own ---- */
::method place private
  expose system
  return system~root"/CRPMSTK"
::method master                            /* or CRP0003 */
  t = ""; if SysIsFile(self~place) then do; s = .stream~new(self~place); t = s~lineIn; s~close; end
  if t~length \= 16 | \t~datatype("X") then call as400Escape "CRP0003", "The host master key is damaged or not defined."
  k = t~x2c; if \.As400Des~odd(k) then call as400Escape "CRP0003", "The host master key is damaged or not defined."; return k
::method hasMaster
  return SysIsFile(self~place)
::method code                              /* the verification code, two bytes.  How IBM made it is not said; ours: the first two of zeros under the key */
  return .As400Des~encrypt(self~master, copies("00"x, 8))~left(2)~c2x
::method weak                              /* .Array of hexadecimal texts; also: those that are weak as a master key, because a variant would be */
  expose variants
  use strict arg also = .false
  base = .array~of(copies("01", 8), copies("FE", 8), copies("1F", 4)copies("0E", 4), copies("E0", 4)copies("F1", 4)); out = base~section(1)
  if also then do u over self~USES~makeArray(" "); do w over base; out~append(w~x2c~bitXor(variants[u])~c2x); end; end
  return out
::method install                           /* a new master key; the key table goes with it (3-4) */
  expose system
  use strict arg job, part1, part2
  self~restricted(job); k = part1~x2c~bitXor(part2~x2c)
  if \.As400Des~odd(k) then call as400Escape "CRP0208", "The master key value has bad parity: every byte needs an odd number of ones."
  if self~weak(.true)~hasItem(k~c2x) then call as400Escape "CRP0209", "The master key value is a weak key value."
  open = .array~new; if self~hasMaster then do r over self~table~rows; open~append(.array~of(r[1], r[2], self~key(r[1], r[2]))); end        /* all are readable, or nothing is changed */
  file = self~place; s = .stream~new(file".new"); s~open("write replace"); s~close; if SysVersion()~pos("Windows") = 0 then address system "chmod 600 '"file".new'"
  s = .stream~new(file".new"); s~open("write replace"); s~lineOut(k~c2x); s~close
  a = .array~new; do o over open; a~append(.array~of(o[1], o[2], self~hidden(o[3], o[2], k))); end; self~replaceAll(a)
  if SysFileMove(file".new", file) \= 0 then do; call SysFileDelete file; call SysFileMove file".new", file; end
  system~record(job, .As400Message~new("*INFO", "", "The host master key was set by job" job".")); return self~code
::method restricted private                /* nothing but this job may be active (5-2) */
  expose system
  use strict arg job
  do s over system~subsystems; if s~active then call as400Escape "CRP0201", "The system is not in a restricted state: ENDSBS" s~qualified"."; end
  do j over system~jobs; if j \== job & (j~status == "ACTIVE" | j~status == "MSGW") then call as400Escape "CRP0201", "The system is not in a restricted state: job" j "is active."; end
/* ---- the cross-domain key table, QUSRSYS/QACRKTBL ---- */
::method table
  expose system
  f = system~library("QUSRSYS")~find("QACRKTBL", "*FILE"); if f \== .nil then return f
  d = .array~of("     A" || copies(" ", 38) || "UNIQUE", "     A          R CRKTBL", ddsLine(" ", "KEYNAME", 10, "A", ""), ddsLine(" ", "KEYUSE", 4, "A", ""), ddsLine(" ", "KEYVALUE", 16, "A", ""), "     A          K KEYNAME", "     A          K KEYUSE")
  f = .As400PhysicalFile~fromDds("QACRKTBL", d, "Cross-domain keys"); f~public = "*EXCLUDE"; system~library("QUSRSYS")~add(f); f~createTable; return f
::method replaceAll private
  use strict arg rows
  f = self~table; f~library~database~commit(f~difference(f~rows, rows, .false)); f~touched
::method hidden private                    /* a cross-domain key as it stands in the table: under the variant for its use */
  expose variants
  use strict arg value, use, master = (self~master)
  return .As400Des~encrypt(master~bitXor(variants[use]), value)~c2x
::method key                               /* its value; CRP0007 when there is none, CRP0006 when it is damaged */
  expose variants
  use strict arg name, use
  m = self~master; n = name~strip~upper; do r over self~table~rows
    if r[1] \== n | r[2] \== use then iterate
    k = ""; if r[3]~length = 16 & r[3]~datatype("X") then k = .As400Des~decrypt(m~bitXor(variants[use]), r[3]~x2c); if k \== "" then if .As400Des~odd(k) then return k
    call as400Escape "CRP0006", "Key" n "with use" use "is damaged."
  end
  call as400Escape "CRP0007", "Key" n "with use" use "is not found in the key table."
::method putKey                            /* new: .true for ADDCRSDMNK, .false for CHGCRSDMNK */
  use strict arg name, use, value, new
  n = as400Name(name, "key name"); if self~USES~wordPos(use) = 0 then call as400Escape "CPD0084", "The use of a key is" self~USES", not '"use"'."
  if value~length \= 16 | \value~datatype("X") then call as400Escape "CRP0601", "The key value is 16 hexadecimal characters."; k = value~x2c
  if \.As400Des~odd(k) then call as400Escape "CRP0601", "The key value has bad parity: every byte needs an odd number of ones."; if self~weak~hasItem(k~c2x) then call as400Escape "CRP0601", "The key value is a weak key value."
  h = self~hidden(k, use); a = .array~new; there = .false; do r over self~table~rows; if r[1] == n & r[2] == use then do; there = .true; iterate; end; a~append(r); end
  if there & new then call as400Escape "ALC0061", "Key" n "with use" use "is in the key table already; CHGCRSDMNK changes it."; if \there & \new then call as400Escape "CRP0007", "Key" n "with use" use "is not found in the key table."
  a~append(.array~of(n, use, h)); self~replaceAll(a)
::method removeKeys                        /* -> how many */
  use strict arg name, use
  n = name~strip~upper; a = .array~new; gone = 0
  do r over self~table~rows; hit = (n == "*ALL" | n == r[1] | n~right(1) == "*" & n~left(1) \== "*" & r[1]~abbrev(n~strip("T", "*"))) & (use == "*ALL" | use == r[2]); if hit then gone += 1; else a~append(r); end
  if gone = 0 then call as400Escape "CRP0007", "Key" n "with use" use "is not found in the key table."; self~replaceAll(a); return gone
/* random bytes: of the host when it has them.  Else they are calculated, and that is what the manual calls pseudo-random */
::method random private
  use strict arg n
  s = .stream~new("/dev/urandom"); if s~query("exists") \== "" then if s~open("read shared") == "READY:" then do; t = s~charIn(, n); s~close; if t~length = n then return t; end
  t = ""; do while t~length < n; t = t || .As400Des~encrypt(self~master, (time("L") || random(0, 999999999))~translate("", ":.")~space(0)~right(16, "0")~x2c); end; return t~left(n)
/* ---- data encrypting keys: they are only seen under the master key ---- */
::method newKey                            /* GENCPHK: the key itself; the caller gets it only encrypted */
  return .As400Des~madeOdd(self~random(8))
::method underMaster
  use strict arg key
  return .As400Des~encrypt(self~master, key)
::method outOfMaster
  use strict arg key
  return .As400Des~decrypt(self~master, key)
::method under
  use strict arg key, name, use
  return .As400Des~encrypt(self~key(name, use), key)
::method outOf
  use strict arg key, name, use
  return .As400Des~decrypt(self~key(name, use), key)
/* ---- CPHDTA (5-6 to 5-10) ---- -> .Array of .Array(result, length without padding) */
::method cipher
  use strict arg data, key, option, underMaster, chain, first, pad, padWith
  if option == "*SCPH" then do
    if data~length \= 16 | \data~datatype("X") | data~pos(" ") > 0 then call as400Escape "CRP0051", "DATA for *SCPH is 16 hexadecimal characters."
    if underMaster | chain | pad then call as400Escape "CRP0002", "*SCPH goes with KTYPE(*CLEAR), CHAIN(*NO) and PAD(*NO)."
    return .array~of(.As400Des~encrypt(key, data~x2c)~c2x, 16)
  end
  if \underMaster & (chain | pad) then call as400Escape "CRP0002", "With CHAIN or PAD the key is given under the master key: KTYPE(*CIPHER)."
  n = data~length; if n = 0 | n > 65528 | pad & option == "*ECPH" & n >= 65528 then call as400Escape "CRP0002", "DTALEN is 1 to 65528, and less with PAD(*YES)."
  if underMaster then key = self~outOfMaster(key)
  if option == "*ECPH" then do
    if pad then data = self~padded(data, padWith)
    if data~length // 8 > 0 & \chain then call as400Escape "CRP0002", "Without CHAIN and PAD the length is a multiple of 8."
    if chain then r = .As400Des~chain(key, data, first); else r = .As400Des~encrypt(key, data); return .array~of(r, r~length)
  end
  if n // 8 > 0 & (\chain | pad) then call as400Escape "CRP0002", "The length is a multiple of 8, unless it was chained and not padded."
  if chain then r = .As400Des~unchain(key, data, first); else r = .As400Des~decrypt(key, data)
  if \pad then return .array~of(r, n); k = r~right(1)~c2d; if k < 1 | k > 8 then call as400Escape "CRP0002", "There is no count of pad characters at the end: another key, or not padded."; return .array~of(r, n - k)
::method padded private                    /* to the next multiple of 8, also when it is one already; the last byte counts them, and itself (2-3) */
  use strict arg data, with
  k = 8 - data~length // 8; return data || copies(with, k - 1) || d2c(k)
::method mac                               /* GENMAC: the last 8 bytes of the chain (5-16) */
  use strict arg data, key, first, pad, padWith
  if data~length = 0 | data~length >= 32760 then call as400Escape "CRP0052", "DTALEN is 1 to 32759."; if pad then data = self~padded(data, padWith)
  return .As400Des~chain(self~outOfMaster(key), data, first)~right(8)
/* ---- PINs (4-1 to 4-4) ---- */
::method pinFrom                           /* 16 digits */
  use strict arg name, decimals, validation
  if decimals~length \= 16 | decimals~verify("0123456789") > 0 then call as400Escape "CRP1101", "DECTBL is 16 digits."; self~hexadecimal(validation, "CRP1104", "VLDDTA")
  return .As400Des~encrypt(self~key(name, "*PIN"), validation~x2c)~c2x~translate(decimals, "0123456789ABCDEF")
::method hexadecimal private
  use strict arg t, id, what
  if t~length \= 16 | t~upper~verify("0123456789ABCDEF") > 0 then call as400Escape id, what "is 16 hexadecimal characters."
::method verifyPin                         /* .true or .false */
  use strict arg inKey, pin, name, decimals, validation, check, padWith, offset
  self~hexadecimal(pin, "CRP1103", "ENCPIN"); if \check~datatype("W") | check < 1 | check > 16 then call as400Escape "CRP1105", "PINCHKLEN" check "is not valid: 1 to 16."
  if padWith \== "" then if padWith~length \= 1 | \padWith~datatype("X") then call as400Escape "CRP1106", "PINPADCHAR" padWith "is not valid: one hexadecimal character."
  if offset == "" then offset = copies("0", 16); if offset~length \= 16 | offset~verify("0123456789") > 0 then call as400Escape "CRP1107", "OFFSET is 16 digits."
  made = self~pinFrom(name, decimals, validation); t = ""; do i = 1 to 16; t = t || (made~substr(i, 1) + offset~substr(i, 1)) // 10; end                     /* no carry */
  given = .As400Des~decrypt(self~key(inKey, "*PIN"), pin~x2c)~c2x; if padWith \== "" then given = given~strip("T", padWith~upper)
  if given == "" | given~verify("0123456789") > 0 | given~length < check then return .false
  return given~right(check) == t~left(given~length)~right(check)
::method translatePin
  use strict arg inKey, pin, outKey
  self~hexadecimal(pin, "CRP1103", "ENCPIN"); return .As400Des~encrypt(self~key(outKey, "*SND"), .As400Des~decrypt(self~key(inKey, "*PIN"), pin~x2c))~c2x

/* the screens: what is typed there is written down nowhere */
::class As400KeyForm public subclass As400Form
::method init
  expose kind support page kept
  use strict arg support, kind, title
  self~init:super("PROMPT", title); page = 1; kept = .directory~new; self~secret = .true; self~lay
::method lay private
  expose kind page
  v = self~values; do i = 1 to 16; n = i~right(2, "0"); v["P"n] = ""; v["V"n] = ""; end; v["PLACE"] = ""
  select
    when wordPos(kind, "ADD CHG") > 0 then do; v["P01"] = "Name of the cross-domain key"; v["P02"] = "Use: *SND *RCV *PIN"; v["P03"] = "Value, 16 hexadecimal"; end
    when kind == "VFY" then v["P01"] = "Verification code, 4 hexadecimal"
    otherwise do; v["P01"] = "Part" page "of the new master key"; v["P02"] = "Bit complement of part" page; if kind == "CHGM" & page = 1 then v["P03"] = "Verification code of the old one"; v["PLACE"] = "Page" page "of 2.  Two people can each know one part."; end
  end
::method key
  expose kind support page kept
  use strict arg job, key
  if key \== "ENTER" then return .nil; v = .array~new; do i = 1 to 3; v[i] = self~values["V"i~right(2, "0")]~strip~upper; end; signal on syntax name wrong
  select
    when kind == "ADD" | kind == "CHG" then do; support~putKey(v[1], v[2], v[3], kind == "ADD"); self~message = "Key" v[1] "with use" v[2] "is in the key table."; self~done = .true; end
    when kind == "VFY" then do; if v[1] == support~code then self~message = "The verification code is correct."; else self~message = "The verification code is NOT that of the host master key."; self~done = .true; end
    otherwise do
      do i = 1 to 2; if v[i]~length \= 16 | \v[i]~datatype("X") then call as400Escape "CRP0002", "A key part is 16 hexadecimal characters."; end; if v[1]~x2c~bitXor(v[2]~x2c) \== copies("FF"x, 8) then call as400Escape "CRP0002", "The second value is not the bit complement of the first."
      if kind == "CHGM" & page = 1 then if v[3] \== support~code then call as400Escape "CRP0002", "The verification code is not that of the host master key."
      if page = 1 then do; kept["PART"] = v[1]; page = 2; self~lay; return .nil; end
      self~message = "The host master key is set.  Its verification code is" support~install(job, kept["PART"], v[1])"."; self~done = .true
    end
  end
  return .nil
wrong:
  self~message = as400Caught(condition("O"))~string; return .nil

::class As400CryptoCommands public mixinclass Object
::method crypto private
  return self~system~cryptography
/* The commands that give keys and data as bytes.  FORMAT(*HEX), ours: all of them as hexadecimal characters.  *CHAR, as in the manual: X'..' or characters; what
   comes back is any byte */
::method bytesOf private
  use strict arg job, p, name, length = 0
  t = p[name]; if p["FORMAT"] == "*HEX" & t~left(2) \== "X'" then do; if t~length // 2 \= 0 | t~pos(" ") > 0 | t \== "" & \t~datatype("X") then call as400Escape "CRP0002", name "is not hexadecimal."; b = t~x2c; end
  else if t~left(2)~upper == "X'" & t~right(1) == "'" then do; h = t~substr(3, t~length - 3); if \h~datatype("X") then call as400Escape "CRP0002", name "is not hexadecimal."; b = h~x2c; end
  else do; if \job~carriesBytes then call as400Escape "ALC0060", name "would lose bytes on its way out of the program.  FORMAT(*HEX) with hexadecimal characters works."; b = as400BytesOf(t); end
  if length = 0 then return b; if p["FORMAT"] \== "*HEX" & t~left(2)~upper \== "X'" then b = b~left(length, "40"x); if b~length \= length then call as400Escape "CRP0002", name "has" b~length "bytes, and" length "are needed."; return b
::method giveBytes private
  use strict arg job, p, name, bytes
  if p["FORMAT"] == "*HEX" then job~giveBack(name, bytes~c2x); else job~giveBackBytes(name, bytes)
::method dataOf private                    /* DATA in its DTALEN */
  use strict arg job, p, id
  n = p["DTALEN"]; if \n~datatype("W") | n < 1 then call as400Escape "CRP0052", "DTALEN is not a length."; b = self~bytesOf(job, p, "DATA"); hexadecimal = p["FORMAT"] == "*HEX" | p["DATA"]~left(2)~upper == "X'"
  if b~length < n then if hexadecimal then call as400Escape id, "DTALEN" n "exceeds the length of DATA."; else b = b~left(n, "40"x); return b~left(n)
::method firstOf private                   /* ICV */
  use strict arg job, p
  if p["ICV"] == "*NONE" then return copies("00"x, 8); return self~bytesOf(job, p, "ICV", 8)
::method do_cphdta
  use strict arg job, p
  if p["OPTION"] == "*SCPH" then do; if p["DTALEN"] \= 16 then call as400Escape "CRP0002", "DTALEN is 16 for *SCPH."; r = self~crypto~cipher(p["DATA"]~upper, self~bytesOf(job, p, "CPHK", 8), "*SCPH", p["KTYPE"] == "*CIPHER", p["CHAIN"] == "*YES", "", p["PAD"] == "*YES", ""); job~giveBack("RTNVAR", r[1]); job~giveBack("RTNDTALEN", 16); return; end
  r = self~crypto~cipher(self~dataOf(job, p, "CRP0050"), self~bytesOf(job, p, "CPHK", 8), p["OPTION"], p["KTYPE"] == "*CIPHER", p["CHAIN"] == "*YES", self~firstOf(job, p), p["PAD"] == "*YES", self~bytesOf(job, p, "PADCHAR", 1)); self~giveBytes(job, p, "RTNVAR", r[1]); job~giveBack("RTNDTALEN", r[2])
::method do_genmac
  use strict arg job, p
  self~giveBytes(job, p, "RTNVAR", self~crypto~mac(self~dataOf(job, p, "CRP0055"), self~bytesOf(job, p, "CPHK", 8), self~firstOf(job, p), p["PAD"] == "*YES", self~bytesOf(job, p, "PADCHAR", 1)))
::method do_enccphk
  use strict arg job, p
  self~giveBytes(job, p, "CPHK", self~crypto~underMaster(self~bytesOf(job, p, "CLRK", 8)))
::method do_encfrmmstk
  use strict arg job, p
  c = self~crypto; k = c~outOfMaster(self~bytesOf(job, p, "CPHK", 8)); a = c~under(k, p["CRSDMNK1"], "*SND"); if p["CRSDMNK2"] \== "*NONE" then b = c~under(k, p["CRSDMNK2"], "*SND"); self~giveBytes(job, p, "KRTNVAR1", a); if p["CRSDMNK2"] \== "*NONE" then self~giveBytes(job, p, "KRTNVAR2", b)
::method do_enctomstk
  use strict arg job, p
  c = self~crypto; self~giveBytes(job, p, "CPHK", c~underMaster(c~outOf(self~bytesOf(job, p, "ENCCPHK", 8), p["CRSDMNK"], "*RCV")))
::method do_gencphk
  use strict arg job, p
  c = self~crypto; k = c~newKey; a = .array~of("CPHK", c~underMaster(k)); if p["SNDCRSDMNK"] \== "*NONE" then a~appendAll(.array~of("SNDRTNVAR", c~under(k, p["SNDCRSDMNK"], "*SND"))); if p["RCVCRSDMNK"] \== "*NONE" then a~appendAll(.array~of("RCVRTNVAR", c~under(k, p["RCVCRSDMNK"], "*RCV")))
  do i = 1 to a~items by 2; self~giveBytes(job, p, a[i], a[i + 1]); end
::method do_genpin
  use strict arg job, p
  job~giveBack("PINRTNVAR", self~crypto~pinFrom(p["PINVLDK"], p["DECTBL"], p["VLDDTA"]~upper))
::method do_vfypin
  use strict arg job, p
  a = p["PINPADCHAR"]; if a == "*NONE" then a = ""; o = p["OFFSET"]; if o == "*NONE" then o = ""; job~giveBack("RTNVAR", \self~crypto~verifyPin(p["INPINPTCK"], p["ENCPIN"]~upper, p["PINVLDK"], p["DECTBL"], p["VLDDTA"]~upper, p["PINCHKLEN"], a, o))
::method do_trnpin
  use strict arg job, p
  job~giveBack("RTNVAR", self~crypto~translatePin(p["INPINPTCK"], p["ENCPIN"]~upper, p["OUTPINPTCK"]))
/* keys */
::method do_setmstk
  use strict arg job, p
  job~fill(.As400KeyForm~new(self~crypto, "SETM", "Set Master Key"))
::method do_chgmstk
  use strict arg job, p
  c = self~crypto; ignore = c~master; job~fill(.As400KeyForm~new(c, "CHGM", "Change Master Key"))
::method do_vfymstk
  use strict arg job, p
  c = self~crypto; ignore = c~master; job~fill(.As400KeyForm~new(c, "VFY", "Verify Master Key"))
::method do_addcrsdmnk
  use strict arg job, p
  c = self~crypto; ignore = c~master; job~fill(.As400KeyForm~new(c, "ADD", "Add Cross-Domain Key"))
::method do_chgcrsdmnk
  use strict arg job, p
  c = self~crypto; ignore = c~master; job~fill(.As400KeyForm~new(c, "CHG", "Change Cross-Domain Key"))
::method do_rmvcrsdmnk
  use strict arg job, p
  job~complete(self~crypto~removeKeys(p["CRSDMNK"], p["KUSE"]) "keys are removed.")
::method do_gencrsdmnk                     /* names of ten places, the last four a number (5-19); the list is the only place where the values are ever seen */
  use strict arg job, p
  c = self~crypto; ignore = c~master; b = as400Name(p["CRSDMNK"], "key name"); if p["SEED"]~length \= 16 | \p["SEED"]~datatype("X") then call as400Escape "CRP0605", "SEED is 16 hexadecimal characters."; n = p["NBR"]; if \n~datatype("W") | n < 1 then call as400Escape "CRP0606", "NBR" n "is not valid."
  if b~length > 6 then if \b~substr(7)~datatype("W") then call as400Escape "CRP0002", "Places 7 to 10 of the name are digits."; if b~length < 10 then b = b~left(9, "0")"1"; from = b~right(4) + 0; if from + n > 10000 then call as400Escape "CRP0602", "A key name cannot be generated past" b~left(6)"9999."
  names = .array~new; do i = 0 to n - 1; names~append(b~left(6) || (from + i)~right(4, "0")); end; do r over c~table~rows; if r[2] == p["KUSE"] & names~hasItem(r[1]) then call as400Escape "ALC0061", "Key" r[1] "with use" r[2] "is in the key table already."; end
  l = .array~of("Cross-domain keys that were generated, use" p["KUSE"]".  Keep this list in a safe place, and delete it here.", ""); seed = p["SEED"]~x2c
  do name over names; do until \c~weak~hasItem(k~c2x); seed = .As400Des~encrypt(c~newKey, seed); k = .As400Des~madeOdd(seed); end; c~putKey(name, p["KUSE"], k~c2x, .true); l~append(name~left(12) k~c2x); end
  f = self~system~library("QGPL")~find("QPRINT", "*OUTQ")~spool("QPCRGENX", job~string, l); job~complete(n "keys are generated; their values are in spooled file" f~number".")

/* Bytes of the machine as a text of the platform, one character for each byte, and nothing is lost: the 95 that ASCII can print are that character, and
   the other 161 are the 161 codes that no character has.  So a command with any bytes in it can be read like any other. */
::routine as400TextOf public
  use strict arg bytes
  return bytes~translate(as400ByteTable(), xrange("00"x, "FF"x))
::routine as400BytesOf public
  use strict arg text
  return text~translate(xrange("00"x, "FF"x), as400ByteTable())
::routine as400ByteTable
  if .local~hasEntry("AS400.BYTES") then return .local["AS400.BYTES"]
  signs = toEbcdic(xrange("20"x, "7E"x)); rest = xrange("00"x, "1F"x) || xrange("7F"x, "FF"x); n = 0; t = ""
  do b = 0 to 255; c = d2c(b); k = signs~pos(c); if k > 0 then t = t || d2c(31 + k); else do; n += 1; t = t || rest~substr(n, 1); end; end
  .local["AS400.BYTES"] = t; return t
