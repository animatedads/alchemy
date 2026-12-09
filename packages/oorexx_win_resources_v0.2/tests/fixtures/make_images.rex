/* make_images.rex -- writes the picture files that images.rc compiles into images.res
 * and images.dll, for oorexx_win_resources v0.2's resourceData tests (ooDialog/WASM's
 * ResourceImage).  Each file is small, made by rule, and the same every run:
 *   pic.bmp    8 x 4, 24 bits: the left half red, the right half blue
 *   app.ico    two images, 32 x 32 green and 16 x 16 yellow, 32 bits each
 *   point.cur  one 32 x 32 image, 32 bits, black, its hot spot at 3, 5
 * The built files are committed; build.sh runs this before llvm-rc.
 * Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 2026-12-09. */
here = filespec("location", .context~package~name)
call write here"pic.bmp", bmpFile()
call write here"app.ico", iconFile(1, .array~of(dib(32, "00C000"x), dib(16, "00FFFF"x)), .nil)
call write here"point.cur", iconFile(2, .array~of(dib(32, "000000"x)), .array~of(3, 5))
say "make_images: pic.bmp app.ico point.cur written"
return 0

write: procedure
  use arg name, bytes
  call SysFileDelete name
  s = .stream~new(name)
  s~open("write replace")
  s~charOut(bytes)
  s~close
  return

u16: return reverse(x2c(d2x(arg(1), 4)))
u32: return reverse(x2c(d2x(arg(1), 8)))

/* a .bmp file: 14 bytes of file header, then the 40 of the info header, then the rows,
   bottom row first, each blue, green, red, padded to 4 bytes (24 bytes a row here) */
bmpFile: procedure
  w = 8; h = 4
  row = copies("0000FF"x, w / 2) || copies("FF0000"x, w / 2)   -- (blue, green, red): red, then blue
  pixels = copies(row, h)
  info = u32(40) || u32(w) || u32(h) || u16(1) || u16(24) || u32(0) || u32(length(pixels)) || u32(2835) || u32(2835) || u32(0) || u32(0)
  return "BM" || u32(14 + 40 + length(pixels)) || u32(0) || u32(14 + 40) || info || pixels

/* one icon or cursor image: an info header of twice the height, 32-bit pixels of one
   colour (bgr given, alpha FF), then the AND mask, all 0 (rows padded to 4 bytes) */
dib: procedure
  use arg size, bgr
  pixels = copies(bgr || "FF"x, size * size)
  mask = copies("00"x, ((size + 31) % 32) * 4 * size)
  info = u32(40) || u32(size) || u32(size * 2) || u16(1) || u16(32) || u32(0) || u32(length(pixels) + length(mask)) || u32(0) || u32(0) || u32(0) || u32(0)
  return info || pixels || mask

/* an .ico (type 1) or .cur (type 2) file: a directory of 16-byte entries, then the
   images; a cursor's entry holds its hot spot where an icon's holds planes and bits */
iconFile: procedure
  use arg type, images, hot
  dir = u16(0) || u16(type) || u16(images~items)
  at = 6 + 16 * images~items
  body = ""
  do img over images
    size = c2d(reverse(substr(img, 5, 4)))
    if type == 2 then extra = u16(hot[1]) || u16(hot[2])
    else extra = u16(1) || u16(32)
    dir = dir || d2c(size // 256) || d2c(size // 256) || "00"x || "00"x || extra || u32(length(img)) || u32(at)
    at = at + length(img)
    body = body || img
  end
  return dir || body
