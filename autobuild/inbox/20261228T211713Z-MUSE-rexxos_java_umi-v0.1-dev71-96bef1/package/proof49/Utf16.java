import java.nio.charset.StandardCharsets;
/* dev49 UTF-16 semantics proof. Architecture: Tom Dyer.
   Written by Muse (Muse Spark 1.3). Golden summary produced by
   running check() on a host JVM; guest must match byte for byte. */
public class Utf16 {
  static String hex(byte[] b){ StringBuilder s=new StringBuilder();
    for(int i=0;i<b.length;i++){ int v=b[i]&255; if(v<16)s.append('0');
      s.append(Integer.toHexString(v)); } return s.toString(); }
  public static String check(String input) throws Exception {
    String greek="\u03b1\u03b2\u0393";          // alpha beta Gamma
    String cyr="\u0416\u044f";                  // Zhe ya
    String turk="\u0130\u0131\u011e\u015f";     // I-dot dotless-i G-breve s-cedilla
    String astral="a\ud83d\ude00b";             // a emoji b
    String comb="e\u0301";                      // e + combining acute
    String nul="x\u0000y";
    StringBuilder o=new StringBuilder();
    o.append(greek.length()).append(',').append((int)greek.charAt(0)).append(',')
     .append(greek.codePointAt(2)).append(',').append(greek.hashCode()).append(';');
    o.append(cyr.length()).append(',').append(cyr.toLowerCase()).append(',')
     .append(cyr.toUpperCase()).append(';');
    o.append(turk.length()).append(',').append(turk.toLowerCase()).append(';');
    o.append(astral.length()).append(',').append(astral.codePointCount(0,4)).append(',')
     .append(astral.codePointAt(1)).append(',').append((int)astral.charAt(1)).append(',')
     .append((int)astral.charAt(2)).append(',').append(astral.offsetByCodePoints(0,2)).append(',')
     .append(astral.indexOf(0x1F600)).append(',').append(astral.substring(1,3).length()).append(';');
    o.append(comb.length()).append(',').append(comb.codePointCount(0,2)).append(',')
     .append(nul.length()).append(',').append((int)nul.charAt(1)).append(';');
    o.append(greek.indexOf("\u03b2")).append(',').append(greek.lastIndexOf(0x3b1)).append(',')
     .append(greek.startsWith("\u03b1")).append(',').append(greek.endsWith("\u0393")).append(',')
     .append(greek.contains(cyr)).append(',').append(greek.compareTo(cyr)<0).append(',')
     .append(greek.equalsIgnoreCase("\u0391\u0392\u03b3")).append(';');
    StringBuilder sb=new StringBuilder(greek);
    sb.append((char)0x3b4).appendCodePoint(0x1F600).insert(1,cyr).deleteCharAt(0);
    o.append(sb.length()).append(',').append(sb.toString()).append(';');
    o.append(new StringBuilder(astral).reverse().toString()).append(';');
    o.append(hex(greek.getBytes(StandardCharsets.UTF_8))).append(',')
     .append(hex(greek.getBytes(StandardCharsets.UTF_16BE))).append(',')
     .append(hex(greek.getBytes("UTF-16LE"))).append(',')
     .append(hex("A".getBytes(StandardCharsets.UTF_16))).append(';');
    o.append(new String(greek.getBytes(StandardCharsets.UTF_16BE),StandardCharsets.UTF_16BE)).append(',')
     .append(new String(new byte[]{(byte)0xce,(byte)0xb1},StandardCharsets.UTF_8)).append(',')
     .append(new String(new char[]{0x3b1,0xd83d,0xde00}).length()).append(',')
     .append(greek.toCharArray().length).append(',').append((int)greek.toCharArray()[1]).append(';');
    o.append(String.format("[%5s|%-5s|%c]",greek,"ab",0x3b1)).append(';');
    o.append(quote(input)).append(',').append(input.length()).append(',')
     .append(input.hashCode()).append(',').append(quote(astral));
    return o.toString();
  }
  /* Canon.quote algorithm (Marc/Claude), for source-only runs
     where Canon.class slot is absent; canonCheck uses real Canon. */
  static String quote(String s){ StringBuilder b=new StringBuilder("\"");
    for(int i=0;i<s.length();i++){ int c=s.charAt(i);
      if(c=='"')b.append("\\\""); else if(c=='\\')b.append("\\\\");
      else if(c==10)b.append("\\n"); else if(c==13)b.append("\\r");
      else if(c==9)b.append("\\t"); else if(c==8)b.append("\\b");
      else if(c==12)b.append("\\f");
      else if(c<32||c>126)b.append(String.format("\\u%04x",c));
      else b.append((char)c); }
    return b.append('"').toString(); }
  public static String canonCheck(String input){
    return Canon.quote(input)+","+input.length()+","+Canon.quote("a\ud83d\ude00b"); }
  public static void main(String[] a) throws Exception { System.out.println(check(a[0])); }
}
