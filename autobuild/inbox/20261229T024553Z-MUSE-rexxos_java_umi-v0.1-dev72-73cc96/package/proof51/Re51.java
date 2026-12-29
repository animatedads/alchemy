import java.util.regex.*;
/* dev51 regex code-point semantics proof. Architecture: Tom Dyer.
   Written by Muse (Muse Spark 1.3). make_regex.py generates the
   equivalent Re51.class from text (no javac on the build host), so
   the waves gate in the source-only Autobuild submission; this
   source is the readable record and produces the same summary on
   a host JVM. */
public class Re51 {
  public static String check(String input) {
    StringBuilder o = new StringBuilder();
    String em = "\ud83d\ude00";                    // astral emoji
    o.append("\u03b1\u03b2\u0393".matches("\u03b1.\u0393")).append(',');
    o.append("\u03b1\u03b2".matches("[\u03b1-\u03c9]+")).append(',');
    o.append("\u0393".matches("[\u03b1-\u03c9]")).append(';');
    o.append(em.matches(".")).append(',');
    o.append(em.matches("..")).append(',');
    o.append(("a" + em + "b").matches("a.b")).append(',');
    o.append(("a" + em + "b").replaceAll(".", "X")).append(',');
    o.append(("a" + em + "b").split("").length).append(',');
    o.append(("a" + em + "b").split("")[1]).append(';');
    o.append(em.matches("[\ud83d\ude00-\ud83d\ude4f]")).append(',');
    o.append(em.matches("[^a]")).append(',');
    o.append("a".matches("[^a]")).append(';');
    Matcher m = Pattern.compile("(\u03b1+)(" + em + "*)")
        .matcher("\u03b1\u03b1" + em + "x");
    o.append(m.find()).append(',').append(m.start()).append(',')
     .append(m.end()).append(',').append(m.group(1)).append(',')
     .append(m.group(2)).append(',').append(m.groupCount()).append(',')
     .append(m.start(2)).append(',').append(m.end(2)).append(',')
     .append(m.find()).append(';');
    o.append("\u03b1\u03b2-\u0393\u03b4"
        .replaceAll("(\\S+)-(\\S+)", "$2/$1")).append(',');
    o.append("a1".replaceAll("\\d", "\\$")).append(',');
    o.append("\u03b1\u03b2".replaceAll("", "-")).append(';');
    o.append("\u03b1,\u03b2,,\u0393,".split(",").length).append(',');
    o.append("\u03b1,\u03b2,,\u0393,".split(",", -1).length).append(',');
    o.append("\u03b1,\u03b2,,\u0393,".split(",", 2).length).append(',');
    o.append("\u03b1,\u03b2,,\u0393,".split(",", 2)[1]).append(',');
    o.append("aaa".split("a").length).append(',');
    o.append("".split(",").length).append(',');
    o.append("".split(",")[0].length()).append(',');
    o.append("abc".split("").length).append(';');
    o.append(Pattern.compile("\u03b1\u03b2\u03b3",
        Pattern.CASE_INSENSITIVE).matcher("\u0391\u0392\u0393")
        .matches()).append(',');
    o.append("\u0391\u0392\u0393".matches("(?i)\u03b1\u03b2\u03b3"))
     .append(',');
    o.append("a\nb".matches("(?s)a.b")).append(',');
    o.append("a\nb".matches("a.b")).append(',');
    Matcher mm = Pattern.compile("^\u03b2", Pattern.MULTILINE)
        .matcher("\u03b1\n\u03b2");
    o.append(mm.find()).append(',').append(mm.start()).append(',');
    o.append(Pattern.compile("^\u03b2").matcher("\u03b1\n\u03b2")
        .find()).append(';');
    o.append("\u03b11".matches("\\D\\d")).append(',');
    o.append(" ".matches("\\s")).append(',');
    o.append("\u00a0".matches("\\s")).append(',');
    o.append("\u00e9".matches("\\u00e9")).append(',');
    o.append(em.matches("\\x{1F600}")).append(',');
    o.append(em.matches("\\ud83d")).append(',');
    o.append("\ud83d".matches("\\ud83d")).append(',');
    o.append("\u03b1".matches("\\w")).append(',');
    o.append("_".matches("\\w")).append(';');
    o.append("\u03b1\u03b1\u03b1".replaceFirst("\u03b1+?", "X"))
     .append(',');
    o.append("\u03b1\u03b1\u03b1".replaceFirst("\u03b1+", "X"))
     .append(',');
    Matcher lm = Pattern.compile("\u03b1+?")
        .matcher("\u03b1\u03b1\u03b1");
    o.append(lm.find()).append(',').append(lm.group()).append(',')
     .append(lm.end()).append(';');
    o.append("\u03b1\u03b2\u03b1\u03b2".matches("(\u03b1\u03b2)+"))
     .append(',');
    o.append("\u03b1\u03b2\u0393".matches("(\u03b1|\u03b2)*\u0393"))
     .append(',');
    o.append("\u03b1\u03b2\u03b1\u03b2"
        .matches("(\u03b1\u03b2){2,3}")).append(',');
    o.append("\u03b1\u03b2".matches("(\u03b1\u03b2){2,3}")).append(';');
    Matcher dm = Pattern.compile("\u03b2$").matcher("\u03b1\u03b2\n");
    o.append(dm.find()).append(',').append(dm.start()).append(',')
     .append(dm.end()).append(',');
    o.append("\u03b1\u03b2\n".matches("\u03b1\u03b2$")).append(';');
    o.append("a".repeat(5000).matches("a+")).append(',');
    o.append("a".repeat(5000).matches("a{5000}")).append(',');
    o.append(em.repeat(100).matches(".{100}")).append(',');
    o.append(em.repeat(100).matches(".{200}")).append(',');
    o.append("\u03b1".repeat(3000).replaceAll("\u03b1+", "X"))
     .append(';');
    o.append(Pattern.compile(",").split("\u03b1,\u03b2").length)
     .append(',');
    o.append(Pattern.compile("[\u03b1-\u03c9]+")
        .matcher("\u03b1\u03b2 \u0393").replaceAll("X")).append(',');
    Matcher la = Pattern.compile("\u03b1+")
        .matcher("\u03b1\u03b1\u03b2");
    o.append(la.lookingAt()).append(',').append(la.end()).append(',');
    o.append(Pattern.compile("\u03b2").matcher("\u03b1\u03b2")
        .lookingAt()).append(';');
    o.append(input.length()).append(',');
    o.append(input.matches(".+")).append(',');
    o.append(input.replaceAll(".", "#").length());
    return o.toString();
  }
  public static void main(String[] a) { System.out.println(check(a[0])); }
}
