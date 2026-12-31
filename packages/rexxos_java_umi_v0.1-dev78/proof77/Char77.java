// dev77 proof: Character classification from Unicode 15 tables.
// Golden is host JDK 21 output. Before dev77 getType answered 9
// for everything, isLetterOrDigit was cp>=0xc0, isWhitespace
// included NBSP and missed 0x1c-0x1f, digit knew ASCII only and
// forDigit did no validation.
// Architecture: Tom Dyer. Written by Muse (Muse Spark 1.3).
public class Char77 {
  static StringBuilder sb;
  static void p(Object o) { sb.append(o).append(';'); }
  static void row(int cp) {
    p(Character.getType(cp));
    p(Character.isLetter(cp)); p(Character.isDigit(cp));
    p(Character.isLetterOrDigit(cp)); p(Character.isAlphabetic(cp));
    p(Character.isUpperCase(cp)); p(Character.isLowerCase(cp));
    p(Character.isTitleCase(cp)); p(Character.isWhitespace(cp));
    p(Character.isSpaceChar(cp)); p(Character.isISOControl(cp));
    p(Character.isDefined(cp));
    p(Character.isJavaIdentifierStart(cp));
    p(Character.isJavaIdentifierPart(cp));
    p(Character.getNumericValue(cp));
    p(Character.digit(cp, 36)); p(Character.digit(cp, 10));
    p(Character.toTitleCase(cp));
  }
  public static String check(String input) {
    sb = new StringBuilder();
    int[] cps = {0x41,0x61,0x30,0x20,0x09,0x1C,0x7F,0x85,0xA0,0xAD,
      0xB2,0xB3,0xBC,0xC0,0xDF,0x130,0x131,0x1C4,0x1C5,0x1C6,0x1F2,
      0x301,0x378,0x3B1,0x5D0,0x627,0x660,0x669,0x6F0,0x901,0x966,
      0xBE6,0xE01,0x137C,0x1C50,0x2007,0x200B,0x2028,0x2029,0x202F,
      0x203F,0x2040,0x205F,0x20AC,0x2160,0x216B,0x2170,0x2181,0x2460,
      0x24EA,0x3000,0x3042,0x4E2D,0xD800,0xE000,0xFF21,0xFF41,0xFF10,
      0x10123,0x10400,0x10428,0x1D165,0x20000,0x10FFFF,0x110000};
    for (int cp : cps) row(cp);
    p((int)Character.forDigit(0, 10)); p((int)Character.forDigit(9, 10));
    p((int)Character.forDigit(10, 16)); p((int)Character.forDigit(35, 36));
    p((int)Character.forDigit(36, 36)); p((int)Character.forDigit(5, 2));
    p((int)Character.forDigit(-1, 10)); p((int)Character.forDigit(5, 1));
    p((int)Character.forDigit(5, 37));
    p(Character.digit('z', 36)); p(Character.digit('z', 35));
    p(Character.digit(0x660, 10)); p(Character.digit(0xFF21, 16));
    p(Character.digit('5', 1)); p(Character.digit('5', 37));
    // char overloads agree with int overloads on BMP samples
    p(Character.isLetter('A')); p(Character.isDigit(0x660));
    p(Character.getType(0x1C5)); p(Character.isWhitespace(0xA0));
    p(Character.isUpperCase(0x2160)); p(Character.toTitleCase(0x1C6));
    return sb.toString();
  }
}
