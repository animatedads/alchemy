/* Cornerman Teach client. Architecture: Tom Dyer. Coding: Claude (Opus 5.5), 19 Dec 2026. */
package org.rasenfalcon.cornerman.teach;

import java.net.URI;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * Turns what the Teach panel reports from a page into capture steps (sphere cornerman-teach,
 * ct.capture). The page script already refuses to read secret fields; this class applies the
 * same rules again in Java, so a page that lies about a field still cannot get a value recorded.
 */
public final class BrowserRecorder {
    private final List<Map<String, Object>> steps = new ArrayList<>();
    private boolean teaching;

    public synchronized void setTeaching(boolean on) { teaching = on; }

    public synchronized boolean teaching() { return teaching; }

    public synchronized List<Map<String, Object>> steps() { return new ArrayList<>(steps); }

    /** Origin plus path; query and fragment dropped (they carry ids, tokens and search terms). */
    public static String urlTemplate(String url) {
        try {
            URI u = URI.create(url);
            if (u.getScheme() == null || u.getHost() == null) return u.getScheme() == null ? "" : u.getScheme() + ":";
            String port = u.getPort() < 0 ? "" : ":" + u.getPort();
            String path = u.getRawPath() == null || u.getRawPath().isEmpty() ? "/" : u.getRawPath();
            return u.getScheme() + "://" + u.getHost() + port + path;
        } catch (IllegalArgumentException e) {
            return "";
        }
    }

    /** dev15 (WA01): teaching starts on a page that is already open. Its address is the lesson's first step, unless
     *  the last address in the lesson is the same (teaching stopped and started again on one page). */
    public synchronized void startedOn(String url) {
        String t = url == null ? "" : urlTemplate(url);
        if (!teaching || !(t.startsWith("http://") || t.startsWith("https://"))) return;
        for (int i = steps.size() - 1; i >= 0; i--) {
            if (!"NAVIGATE".equals(steps.get(i).get("kind"))) continue;
            if (t.equals(steps.get(i).get("url"))) return;
            break;
        }
        navigated(url);
    }

    public synchronized void navigated(String url) {
        if (!teaching) return;
        String t = urlTemplate(url);
        if (!steps.isEmpty() && "NAVIGATE".equals(steps.get(steps.size() - 1).get("kind"))
            && t.equals(steps.get(steps.size() - 1).get("url"))) return;
        Map<String, Object> m = new LinkedHashMap<>();
        m.put("kind", "NAVIGATE");
        m.put("url", t);
        steps.add(m);
    }

    /** One event from the page's Teach panel (the cornermanTeach binding). */
    @SuppressWarnings("unchecked")
    public synchronized void event(Map<String, Object> e) {
        String t = String.valueOf(e.get("t"));
        if (t.equals("teach")) {
            teaching = Boolean.TRUE.equals(e.get("on"));
            if (teaching && e.get("url") != null) startedOn(String.valueOf(e.get("url")));
            return;
        }
        if (!teaching) return;
        Map<String, Object> el = e.get("el") instanceof Map<?, ?> m ? (Map<String, Object>) m : new LinkedHashMap<>();
        switch (t) {
            case "field" -> field(el, e.get("value"), false);
            case "keep" -> field(el, e.get("value"), true);
            case "click" -> click(el);
            case "mark" -> {
                int before = steps.size();
                mark(String.valueOf(e.get("kind")), el, e.get("text"), e.get("note"));
                if (steps.size() > before && "SPOKEN".equals(e.get("via"))) steps.get(steps.size() - 1).put("via", "SPOKEN");
            }
            default -> { /* unknown event: ignored */ }
        }
    }

    private void field(Map<String, Object> el, Object value, boolean keep) {
        Map<String, Object> f = new LinkedHashMap<>(el);
        f.put("value", value);
        f.put("keep", keep);
        CaptureRules.FieldCapture c = CaptureRules.classifyField(f);
        Map<String, Object> step = new LinkedHashMap<>();
        step.put("kind", "FIELD");
        step.put("locator", locator(el));
        step.putAll(c.toMap());
        Map<String, Object> last = steps.isEmpty() ? null : steps.get(steps.size() - 1);
        if (last != null && "FIELD".equals(last.get("kind")) && sameElement(last, step)) steps.set(steps.size() - 1, step);
        else steps.add(step);
    }

    private void click(Map<String, Object> el) {
        if ("input".equals(CaptureRules.lower(el.get("tag")))) {
            String type = CaptureRules.lower(el.get("type"));
            if (!type.equals("submit") && !type.equals("button") && !type.equals("image")) return; // fields come as "field"
        }
        Map<String, Object> step = new LinkedHashMap<>();
        step.put("kind", "CLICK");
        step.put("locator", locator(el));
        if (CaptureRules.isConfirmAction(el)) step.put("class", CaptureRules.ValueClass.CONFIRM.name());
        steps.add(step);
    }

    private void mark(String kind, Map<String, Object> el, Object text, Object note) {
        if (!List.of("INTEREST", "CHECK", "SUMMARY", "AVOID").contains(kind)) return;
        Map<String, Object> step = new LinkedHashMap<>();
        step.put("kind", kind);
        step.put("locator", locator(el));
        if (text != null && !String.valueOf(text).isBlank()) {
            String s = String.valueOf(text);
            step.put("pageText", CaptureRules.pageText(s.length() > 2000 ? s.substring(0, 2000) : s));
        }
        if (note != null && !String.valueOf(note).isBlank()) step.put("userNote", String.valueOf(note));
        steps.add(step);
    }

    /** Semantic identity first (role, accessible name, heading, form); CSS path only as a fallback. */
    static Map<String, Object> locator(Map<String, Object> el) {
        Map<String, Object> l = new LinkedHashMap<>();
        for (String k : new String[] {"role", "tag", "type", "name", "label", "heading", "form", "css"}) {
            Object v = el.get(k);
            if (v != null && !String.valueOf(v).isEmpty()) l.put(k, String.valueOf(v));
        }
        if (!l.containsKey("label") && el.get("text") != null && !String.valueOf(el.get("text")).isBlank()) {
            l.put("label", String.valueOf(el.get("text"))); // a button's accessible name is its text
        }
        l.put("origin", "PAGE-DERIVED");
        String words = CaptureRules.str(el.get("label")) + " " + CaptureRules.str(el.get("heading"));
        if (CaptureRules.InstructionHint.looksLikeInstruction(words)) l.put("hint", "INSTRUCTION_SHAPED");
        return l;
    }

    @SuppressWarnings("unchecked")
    private static boolean sameElement(Map<String, Object> a, Map<String, Object> b) {
        Map<String, Object> la = (Map<String, Object>) a.get("locator");
        Map<String, Object> lb = (Map<String, Object>) b.get("locator");
        return la != null && lb != null && String.valueOf(la.get("css")).equals(String.valueOf(lb.get("css")))
            && String.valueOf(la.get("name")).equals(String.valueOf(lb.get("name")));
    }
}
