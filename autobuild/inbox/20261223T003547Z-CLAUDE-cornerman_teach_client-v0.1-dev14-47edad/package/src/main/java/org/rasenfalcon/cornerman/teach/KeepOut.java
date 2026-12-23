/* Cornerman Teach client. Architecture: Tom Dyer. Coding: Claude (Opus 5.6), 21 Dec 2026. */
package org.rasenfalcon.cornerman.teach;

import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.regex.Pattern;

/**
 * dev11 (sealed KO01-KO03, REQ-00013747): a lesson with a keep-out rule must not itself teach the way in.
 * Commands that ran in the folder, moved into it or named it are taken out, with their output; so is kept
 * output elsewhere that mentions the folder. Paths are compared as text in the lesson's own form (~ for home).
 * Not seen: a folder reached through a symbolic link, an alias, a script or a shell variable other than HOME.
 */
final class KeepOut {
    private KeepOut() {}

    /** True for a step that is a keep-out rule for a folder. */
    static boolean isRule(Object step) {
        return step instanceof Map<?, ?> m && "AVOID".equals(m.get("kind")) && m.get("path") != null
            && !String.valueOf(m.get("path")).isBlank();
    }

    static List<String> rules(List<?> steps) {
        List<String> out = new ArrayList<>();
        for (Object s : steps) if (isRule(s)) out.add(String.valueOf(((Map<?, ?>) s).get("path")));
        return out;
    }

    /** Path parts, resolved against the folder a command ran in; "." and ".." worked out. */
    static List<String> parts(String path, String cwd) {
        String p = path.replace('\\', '/').replace("${HOME}", "~").replace("$HOME", "~");
        boolean absolute = p.startsWith("/") || p.equals("~") || p.startsWith("~/") || p.matches("[A-Za-z]:/.*");
        String full = absolute || cwd == null || cwd.isEmpty() ? p : cwd.replace('\\', '/') + "/" + p;
        List<String> out = new ArrayList<>();
        for (String c : full.split("/")) {
            if (c.isEmpty() || c.equals(".")) continue;
            if (c.equals("..")) { if (!out.isEmpty()) out.remove(out.size() - 1); } else out.add(c);
        }
        return out;
    }

    /** True if target is the rule's folder or inside it. A target part may be a shell pattern (secret*). */
    static boolean inside(List<String> rule, List<String> target) {
        if (rule.isEmpty() || target.size() < rule.size()) return false;
        for (int i = 0; i < rule.size(); i++) if (!same(rule.get(i), target.get(i))) return false;
        return true;
    }

    private static boolean same(String name, String part) {
        if (name.equals(part)) return true;
        if (part.indexOf('*') < 0 && part.indexOf('?') < 0) return false;
        StringBuilder re = new StringBuilder();
        for (char c : part.toCharArray()) re.append(c == '*' ? ".*" : c == '?' ? "." : Pattern.quote(String.valueOf(c)));
        return name.matches(re.toString());
    }

    /** True if this command goes into the folder: ran there, ended there, or named it. */
    static boolean touches(Map<?, ?> step, String rulePath) {
        if (!"COMMAND".equals(step.get("kind"))) return false;
        String cwd = step.get("cwd") == null ? "" : String.valueOf(step.get("cwd"));
        List<String> rule = parts(rulePath, "");
        if (rule.isEmpty()) return false;
        if (inside(rule, parts(cwd, ""))) return true;
        if (step.get("cwdAfter") != null && inside(rule, parts(String.valueOf(step.get("cwdAfter")), ""))) return true;
        List<String> words = new ArrayList<>();
        if (step.get("argv") instanceof List<?> l) {
            for (Object a : l) {
                String w = a instanceof Map<?, ?> m ? String.valueOf(m.get("arg")) : String.valueOf(a);
                words.add(w);
                words.addAll(List.of(w.split("[=:,]")));
            }
        }
        boolean shell = step.get("text") != null;
        if (shell) words.addAll(List.of(String.valueOf(step.get("text")).split("[\\s'\"`;|&<>()=:,]+")));
        String last = rule.get(rule.size() - 1);
        for (String w : words) {
            if (w.isEmpty()) continue;
            if (inside(rule, parts(w, cwd))) return true;
            // a shell line can change folder part way, so the folder's name anywhere in a path counts
            if (shell && List.of(w.replace('\\', '/').split("/")).contains(last)) return true;
        }
        return false;
    }

    /** Takes out what breaks the lesson's own rules, in place; notes keep pointing at the right step. Returns how many steps changed. */
    @SuppressWarnings("unchecked")
    static int clean(Map<String, Object> lesson) {
        if (!(lesson.get("steps") instanceof List<?> raw)) return 0;
        List<Object> steps = (List<Object>) raw;
        List<String> rules = rules(steps);
        if (rules.isEmpty()) return 0;
        boolean[] keep = new boolean[steps.size()];
        int changed = 0;
        for (int i = 0; i < keep.length; i++) {
            keep[i] = true;
            if (!(steps.get(i) instanceof Map<?, ?> s)) continue;
            for (String r : rules) {
                if (touches(s, r)) { keep[i] = false; break; }
                List<String> rp = parts(r, "");
                if (!rp.isEmpty() && s.get("output") != null && String.valueOf(s.get("output")).contains(rp.get(rp.size() - 1))) {
                    ((Map<String, Object>) s).remove("output");
                    changed++;
                }
            }
            if (!keep[i]) changed++;
        }
        lesson.put("steps", retain(steps, lesson.get("narration"), keep));
        return changed;
    }

    /** The kept steps; each note moves to the last kept step it came after (0: before the first). */
    @SuppressWarnings("unchecked")
    static List<Object> retain(List<Object> steps, Object narration, boolean[] keep) {
        List<Object> out = new ArrayList<>();
        int[] at = new int[keep.length + 1]; // at[k]: new number for a note that came after old step k
        for (int i = 0; i < keep.length; i++) {
            if (keep[i]) out.add(steps.get(i));
            at[i + 1] = keep[i] && !isRule(steps.get(i)) ? out.size() : at[i];
        }
        if (narration instanceof List<?> l) {
            for (Object o : l) {
                if (!(o instanceof Map<?, ?> n) || n.get("afterStep") == null) continue;
                int k = (int) Library.num(n.get("afterStep"));
                ((Map<String, Object>) n).put("afterStep", at[Math.max(0, Math.min(k, keep.length))]);
            }
        }
        return out;
    }

    /** How many steps break the lesson's own keep-out rules; the lesson is not changed. */
    @SuppressWarnings("unchecked")
    static int broken(Map<String, Object> lesson) {
        return clean((Map<String, Object>) Json.parse(Json.write(lesson)));
    }
}
