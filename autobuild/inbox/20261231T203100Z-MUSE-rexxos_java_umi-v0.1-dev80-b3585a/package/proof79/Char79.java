// dev79 proof: full simple case mapping for every code point
// (Character toUpperCase/toLowerCase/toTitleCase, int and char
// forms) plus String full case conversion. Golden is host JDK 21
// output. Before dev79 Character upper/lower used dev49 BMP
// ranges only and answered supplementary pairs unchanged (title
// knew named supplementary blocks); String conversion was BMP
// ranges plus sharp-s and dotted-I only.
// Architecture: Tom Dyer. Written by Muse (Muse Spark 1.3).
public class Char79 {
  static StringBuilder sb;
  static void p(Object o) { sb.append(o).append(';'); }
  static void row(int cp) {
    p(Character.toUpperCase(cp));
    p(Character.toLowerCase(cp));
    p(Character.toTitleCase(cp));
  }
  static void cps(String s) {
    for (int i = 0; i < s.length();) {
      int cp = s.codePointAt(i);
      p(cp);
      i += Character.charCount(cp);
    }
    p(-1);
  }
  public static String check(String input) {
    sb = new StringBuilder();
    int[] cps = {0x41,0x61,0xDF,0x100,0x101,0x130,0x131,0x1C4,0x1C5,
      0x1C6,0x1F0,0x1F2,0x391,0x3A3,0x3B1,0x3C2,0x3C3,0x390,0x3B0,
      0x401,0x410,0x430,0x451,0x531,0x561,0x10A0,0x10D0,0x1C90,
      0x2D00,0x13A0,0xAB70,0xA64A,0xA64B,0x212A,0x212B,0x2160,
      0x2170,0xFF21,0xFF41,0x10400,0x10428,0x104B0,0x104D8,0x10570,
      0x10597,0x10780,0x10CC0,0x10CE0,0x118A0,0x118C0,0x16E40,
      0x16E60,0x1E900,0x1E922,0x1E030,0x1E058,0x20000,0x10FFFF,
      -1,0x110000};
    for (int cp : cps) row(cp);
    // char overloads
    p((int)Character.toUpperCase((char)0x101));
    p((int)Character.toLowerCase((char)0x100));
    p((int)Character.toTitleCase((char)0x1C6));
    p((int)Character.toUpperCase((char)0xAB70));
    p((int)Character.toLowerCase((char)0x13A0));
    p((int)Character.toUpperCase((char)0x10D0));
    p((int)Character.toTitleCase((char)0x10D0));
    p((int)Character.toLowerCase((char)0x1C90));
    // String full conversion, reported as code points
    cps("ßﬀﬁﬂﬃﬄﬅﬆ".toUpperCase());
    cps("İ".toLowerCase());
    cps("ǰΐΰ".toUpperCase());
    cps("ΟΣ".toLowerCase());
    cps("ΟΣΑ".toLowerCase());
    cps("Σ".toLowerCase());
    cps("ΑΣ\u0301".toLowerCase());
    cps("ΑΣ\u0301Β".toLowerCase());
    cps("\uD801\uDC28\uD801\uDC00".toUpperCase()); // Deseret small+cap
    cps("\uD801\uDC28\uD801\uDC00".toLowerCase());
    cps("ﬓ".toUpperCase());
    cps("Ꭰꭰ".toLowerCase());
    cps("Ꭰꭰ".toUpperCase());
    cps("აბგ".toUpperCase());
    cps("Ⴀⴰ".toLowerCase());
    cps("Hello, World! 123".toUpperCase());
    cps("Hello, World! 123".toLowerCase());
    return sb.toString();
  }
}
