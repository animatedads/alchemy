/* As400Des.cls - the Data Encryption Algorithm of FIPS 46 (1977), as Cryptographic Support/400 used it.  Bytes in, bytes out.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), from the public standard; checked against OpenSSL.
 * It is here because the machine had it.  DES has been breakable for decades: nothing that needs a secret today belongs under it. */
::class As400Des public
::constant IP "58 50 42 34 26 18 10 2 60 52 44 36 28 20 12 4 62 54 46 38 30 22 14 6 64 56 48 40 32 24 16 8 57 49 41 33 25 17 9 1 59 51 43 35 27 19 11 3 61 53 45 37 29 21 13 5 63 55 47 39 31 23 15 7"
::constant FP "40 8 48 16 56 24 64 32 39 7 47 15 55 23 63 31 38 6 46 14 54 22 62 30 37 5 45 13 53 21 61 29 36 4 44 12 52 20 60 28 35 3 43 11 51 19 59 27 34 2 42 10 50 18 58 26 33 1 41 9 49 17 57 25"
::constant E "32 1 2 3 4 5 4 5 6 7 8 9 8 9 10 11 12 13 12 13 14 15 16 17 16 17 18 19 20 21 20 21 22 23 24 25 24 25 26 27 28 29 28 29 30 31 32 1"
::constant P "16 7 20 21 29 12 28 17 1 15 23 26 5 18 31 10 2 8 24 14 32 27 3 9 19 13 30 6 22 11 4 25"
::constant PC1 "57 49 41 33 25 17 9 1 58 50 42 34 26 18 10 2 59 51 43 35 27 19 11 3 60 52 44 36 63 55 47 39 31 23 15 7 62 54 46 38 30 22 14 6 61 53 45 37 29 21 13 5 28 20 12 4"
::constant PC2 "14 17 11 24 1 5 3 28 15 6 21 10 23 19 12 4 26 8 16 7 27 20 13 2 41 52 31 37 47 55 30 40 51 45 33 48 44 49 39 56 34 53 46 42 50 36 29 32"
::constant SHIFTS "1 1 2 2 2 2 2 2 1 2 2 2 2 2 2 1"
::constant S1 "E4D12FB83A6C5907 0F74E2D1A6CB9538 41E8D62BFC973A50 FC8249175B3EA06D"
::constant S2 "F18E6B34972DC05A 3D47F28EC01A69B5 0E7BA4D158C6932F D8A13F42B67C05E9"
::constant S3 "A09E63F51DC7B428 D709346A285ECBF1 D6498F30B12C5AE7 1AD069874FE3B52C"
::constant S4 "7DE3069A1285BC4F D8B56F03472C1AE9 A690CB7DF13E5284 3F06A1D8945BC72E"
::constant S5 "2C417AB6853FD0E9 EB2C47D150FA3986 421BAD78F9C5630E B8C71E2D6F09A453"
::constant S6 "C1AF92680D34E75B AF427C9561DE0B38 9EF528C3704A1DB6 432C95FABE17608D"
::constant S7 "4B2EF08D3C975A61 D0B7491AE35C2F86 14BDC37EAF680592 6BD814A7950FE23C"
::constant S8 "D2846FB1A93E50C7 1FD8A374C56B0E92 7B419CE206ADF358 21E74A8DFC90356B"
/* the tables, once: a permutation as an input table of TRANSLATE is much faster than bit after bit */
::method init class
  expose way sp
  way = .directory~new
  do n over .array~of("IP", "FP", "E", "P", "PC1", "PC2"); t = ""; do w over self~sendWith(n, .array~new)~makeArray(" "); t = t || d2c(w); end; way[n] = t; end
  sp = .array~new                                                            /* S and P together: box, six bits -> 32 bits as four bytes */
  do i = 1 to 8
    rows = self~sendWith("S"i, .array~new); sp[i] = .directory~new
    do v = 0 to 63
      b = v~d2x(2)~x2b~right(6); r = (b~left(1)b~right(1))~b2x~x2d; c = b~substr(2, 4)~b2x~x2d; x = rows~word(r + 1)~substr(c + 1, 1)~x2b
      sp[i][b] = self~permute("P", copies("0", 4 * (i - 1)) || x || copies("0", 32 - 4 * i))~b2x~x2c
    end
  end
::method permute class private
  expose way
  use strict arg which, bits
  return way[which]~translate(bits, xrange("01"x, d2c(bits~length)))
/* eight bytes of key -> the sixteen round keys, as bits */
::method keys class
  use strict arg key
  if key~length \= 8 then raise syntax 93.900 array("A DES key has 8 bytes, not" key~length".")
  k = self~permute("PC1", key~c2x~x2b); c = k~left(28); d = k~right(28); out = .array~new
  do n over self~SHIFTS~makeArray(" "); c = c~substr(n + 1) || c~left(n); d = d~substr(n + 1) || d~left(n); out~append(self~permute("PC2", c || d)~b2x~x2c); end
  return out
::method block class                       /* one block; back: decrypt */
  expose sp
  use strict arg keys, data, back = .false
  b = self~permute("IP", data~c2x~x2b); l = b~left(32)~b2x~x2c; r = b~right(32)~b2x~x2c
  do i = 1 to 16
    k = i; if back then k = 17 - i
    x = self~permute("E", r~c2x~x2b)~b2x~x2c~bitXor(keys[k])~c2x~x2b; f = "00000000"x
    do j = 1 to 8; f = f~bitOr(sp[j][x~substr(6 * j - 5, 6)]); end
    n = l~bitXor(f); l = r; r = n
  end
  return self~permute("FP", (r || l)~c2x~x2b)~b2x~x2c
/* ---- 8 bytes each time, with nothing between them ---- */
::method encrypt class
  use strict arg key, data
  return self~each(key, data, .false)
::method decrypt class
  use strict arg key, data
  return self~each(key, data, .true)
::method each class private
  use strict arg key, data, back
  k = self~keys(key); out = .mutableBuffer~new; do i = 1 to data~length by 8; out~append(self~block(k, data~substr(i, 8), back)); end; return out~string
/* Cipher block chaining (SC41-3342, 2-1 to 2-3).  A last piece of less than 8 bytes is taken together with the block before it, encrypted once
 * more; without such a block, with the initial chaining value */
::method chain class
  use strict arg key, data, first
  k = self~keys(key); before = first; out = .mutableBuffer~new
  do i = 1 to data~length by 8; d = data~substr(i, min(8, data~length - i + 1))
    if d~length < 8 then before = d~bitXor(self~block(k, before)~left(d~length)); else before = self~block(k, d~bitXor(before))
    out~append(before)
  end
  return out~string
::method unchain class
  use strict arg key, data, first
  k = self~keys(key); before = first; out = .mutableBuffer~new
  do i = 1 to data~length by 8; d = data~substr(i, min(8, data~length - i + 1))
    if d~length < 8 then out~append(d~bitXor(self~block(k, before)~left(d~length))); else out~append(self~block(k, d, .true)~bitXor(before))
    before = d
  end
  return out~string
/* ---- keys ---- */
::method odd class                         /* has every byte an odd number of ones? */
  use strict arg key
  do c over key~makeArray(""); if c~c2x~x2b~countStr("1") // 2 = 0 then return .false; end; return .true
::method madeOdd class                     /* the last bit of a byte makes it so */
  use strict arg key
  t = ""; do c over key~makeArray(""); if c~c2x~x2b~countStr("1") // 2 = 0 then c = c~bitXor("01"x); t = t || c; end; return t
