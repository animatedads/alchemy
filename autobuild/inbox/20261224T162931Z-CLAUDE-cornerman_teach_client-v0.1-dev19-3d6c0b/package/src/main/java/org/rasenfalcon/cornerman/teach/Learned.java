/* Cornerman Teach client. Architecture: Tom Dyer. Coding: Claude (Opus 5.6), 22 Dec 2026. */
package org.rasenfalcon.cornerman.teach;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

/**
 * dev13 (sealed LC01-LC06): words learned from the user's corrections of spoken notes.
 * A pair is the heard phrase and the right one, each with a neighbouring word, so that "good stuff" is learned
 * and "good" is not. Pairs are only ever offered. They are kept encrypted beside the library, never in a lesson.
 * The file is read at each use, because Teach Terminal and the Library can be open at the same time.
 */
final class Learned {
    static final int MAX = 500;
    private static final String NAME = "_words";
    private static final int RUN = 3;
    private final Path file;
    private final LibraryCrypto crypto;
    private Map<String, Object> memory = new LinkedHashMap<>(); // tests and plain outbox only

    /** Kept in memory: tests. */
    Learned() { this(null, null); }

    Learned(Path libraryDir, LibraryCrypto crypto) {
        this.file = libraryDir == null ? null : libraryDir.resolve(NAME);
        this.crypto = crypto;
    }

    /** Heard phrase to right phrase, oldest first. A phrase that maps to itself is to be left as heard (LC06). */
    @SuppressWarnings("unchecked")
    synchronized Map<String, Object> pairs() throws IOException {
        if (file == null) return new LinkedHashMap<>(memory);
        return Files.exists(file) ? new LinkedHashMap<>((Map<String, Object>) Json.parse(crypto.read(file, NAME))) : new LinkedHashMap<>();
    }

    private void save(Map<String, Object> p) throws IOException {
        while (p.size() > MAX) p.remove(p.keySet().iterator().next());
        if (file == null) memory = p; else crypto.write(file, NAME, Json.write(p));
    }

    synchronized void forget(String heard) throws IOException {
        Map<String, Object> p = pairs();
        if (p.remove(heard) != null) save(p);
    }

    synchronized void forgetAll() throws IOException { save(new LinkedHashMap<>()); }

    /** Learns from one correction; returns how many phrases were learned. */
    synchronized int learn(String heard, String corrected) throws IOException {
        Map<String, String> found = differences(heard, corrected);
        if (found.isEmpty()) return 0;
        Map<String, Object> p = pairs();
        found.forEach((h, r) -> { p.remove(h); p.put(h, r); }); // newest last, replacing an older one
        save(p);
        return found.size();
    }

    /** The user put back words that were corrected automatically: leave them as heard from now on. */
    synchronized void keepAsHeard(String heard, String automatic) throws IOException {
        Map<String, Object> p = pairs();
        differences(heard, automatic).keySet().forEach(h -> { p.remove(h); p.put(h, h); });
        save(p);
    }

    boolean leftAsHeard(String text) throws IOException {
        for (Map.Entry<String, Object> e : pairs().entrySet())
            if (e.getKey().equals(e.getValue()) && phrase(e.getKey()).matcher(text).find()) return true;
        return false;
    }

    /** The text with every learned phrase put right; the same text when there is none. */
    String offer(String text) throws IOException {
        List<Map.Entry<String, Object>> all = new ArrayList<>(pairs().entrySet());
        all.sort((a, b) -> b.getKey().length() - a.getKey().length());
        String t = text;
        for (Map.Entry<String, Object> e : all) if (!e.getKey().equals(e.getValue())) t = phrase(e.getKey()).matcher(t).replaceAll(Matcher.quoteReplacement(String.valueOf(e.getValue())));
        return t;
    }

    private static Pattern phrase(String heard) {
        return Pattern.compile("(?<![\\p{L}\\p{N}'])" + Pattern.quote(heard) + "(?![\\p{L}\\p{N}'])", Pattern.CASE_INSENSITIVE | Pattern.UNICODE_CASE);
    }

    // ---------- what changed ----------

    private static List<String> words(String s) {
        List<String> out = new ArrayList<>();
        for (String w : s.strip().split("\\s+")) {
            String bare = w.replaceAll("^[\"'(\\[\\u201c\\u2018]+|[\"')\\].,;:!?\\u201d\\u2019]+$", "");
            if (!bare.isEmpty()) out.add(bare);
        }
        return out;
    }

    /** The phrases that differ, each with one unchanged neighbour; empty for a rewrite (LC03). */
    static Map<String, String> differences(String heard, String corrected) {
        List<String> a = words(heard), b = words(corrected);
        int n = a.size(), m = b.size();
        int[][] lcs = new int[n + 1][m + 1];
        for (int i = n - 1; i >= 0; i--)
            for (int j = m - 1; j >= 0; j--)
                lcs[i][j] = same(a.get(i), b.get(j)) ? lcs[i + 1][j + 1] + 1 : Math.max(lcs[i + 1][j], lcs[i][j + 1]);
        Map<String, String> out = new LinkedHashMap<>();
        if (n == 0 || (n - lcs[0][0]) * 2 > n) return out;
        int i = 0, j = 0;
        while (i < n || j < m) {
            if (i < n && j < m && same(a.get(i), b.get(j))) { i++; j++; continue; }
            int i0 = i, j0 = j;
            while ((i < n || j < m) && !(i < n && j < m && same(a.get(i), b.get(j)))) {
                if (j >= m || (i < n && lcs[i + 1][j] >= lcs[i][j + 1])) i++; else j++;
            }
            if (i == i0 || j == j0 || i - i0 > RUN || j - j0 > RUN) continue; // only added, only deleted, or too long
            int from = i0, to = i, rf = j0, rt = j;
            if (i < n) { to++; rt++; } else if (i0 > 0) { from--; rf--; } else continue; // no neighbour: too general to learn
            String h = String.join(" ", a.subList(from, to)).toLowerCase(Locale.ROOT);
            String r = String.join(" ", b.subList(rf, rt));
            if ((h + r).matches("(?s).*[0-9<>].*")) continue; // LC04
            out.put(h, r);
        }
        return out;
    }

    private static boolean same(String x, String y) { return x.equalsIgnoreCase(y); }
}
