// dev54 proof cases, host-golden twin of make_regex54.py.
// Architecture: Tom Dyer. Written by Muse (Muse Spark 1.3).
import java.util.regex.*;
public class Re54 {
  public static String check(String input) {
    StringBuilder out = new StringBuilder();
    out.append("aaaa".matches("a*+a")).append(',');
    out.append("aaaa".matches("a*a")).append(',');
    out.append("aaab".matches("a++b")).append(',');
    out.append("aaab".matches("a++ab")).append(',');
    out.append("aaaa".matches("a{2,3}+a")).append(',');
    out.append("aaaaa".matches("a{2,3}+a")).append(',');
    out.append("a".matches("a?+a")).append(',');
    out.append("abc123x".matches("[a-z]++[0-9]++x")).append(';');
    out.append("aaaa".matches("(?>a*)a")).append(',');
    out.append("abc".matches("(?>a|ab)c")).append(',');
    out.append("abc".matches("(?>ab)c")).append(';');
    Matcher m = Pattern.compile("(?<word>[a-z]+)-(?<num>[0-9]+)").matcher("abc-123");
    out.append(m.find()).append(',').append(m.group("word")).append(',')
       .append(m.group("num")).append(',').append(m.group(2)).append(',')
       .append(m.start("num")).append(',').append(m.groupCount()).append(';');
    out.append("abc abc".matches("(?<w>[a-z]+) \\k<w>")).append(',');
    out.append("abc abd".matches("(?<w>[a-z]+) \\k<w>")).append(',');
    out.append("abc-123".replaceAll("(?<w>[a-z]+)-(?<n>[0-9]+)", "${n}/${w}")).append(',');
    out.append("aaa".matches("(?<w>a)+\\k<w>")).append(';');
    out.append("AB".matches("(?i:a)b")).append(',');
    out.append("Ab".matches("(?i:a)b")).append(',');
    out.append("AA".matches("(?i)a(?-i)a")).append(',');
    out.append("Aa".matches("(?i)a(?-i)a")).append(',');
    out.append("aB".matches("a(?i)b")).append(',');
    out.append("Ab".matches("a(?i)b")).append(',');
    out.append("a\nb".matches("a(?s:.)b")).append(',');
    out.append("a\nb".matches("a.b")).append(',');
    out.append("a\nb".replaceAll("(?m:^b)", "X")).append(';');
    out.append(Pattern.compile("a(?-i:b)", Pattern.CASE_INSENSITIVE).matcher("AB").matches()).append(',');
    out.append(Pattern.compile("a(?-i:b)", Pattern.CASE_INSENSITIVE).matcher("Ab").matches()).append(',');
    out.append("aaaa".matches("(a)\\1++a")).append(',');
    out.append("aaaa".matches("(a)\\1+a")).append(';');
    out.append(input.length());
    return out.toString();
  }
  public static void main(String[] a) { System.out.println(check("input")); }
}
