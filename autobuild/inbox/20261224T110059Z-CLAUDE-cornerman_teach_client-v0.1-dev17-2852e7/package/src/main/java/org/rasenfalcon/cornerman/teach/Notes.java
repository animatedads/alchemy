/* Cornerman Teach client. Architecture: Tom Dyer. Coding: Claude (Opus 5.6), 21 Dec 2026. */
package org.rasenfalcon.cornerman.teach;

import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

/**
 * dev11 (sealed TN01-TN03, GT01-GT03, REQ-00013747): the text of notes, typed or spoken.
 * The speech model has the word "git" but cannot tell it from "get" by sound, so a terminal lesson decides by
 * the word that follows: certain cases are corrected with the heard words kept, possible ones are only offered.
 */
final class Notes {
    private Notes() {}

    static final String TYPED = "stated-by-user (typed)";
    static final String CORRECTED = "stated-by-user (spoken, corrected by the user)";

    private static final Pattern GIT_SURE = Pattern.compile(
        "\\b(?:get|kit|gate|gates)(?= (?:commit|push(?! notifications?\\b)|pull|clone|rebase|stash|checkout)\\b)"); // dev14 GT04
    private static final Pattern GIT_MAYBE = Pattern.compile(
        "\\b(?:get|good|kit|gate|gates)(?= (?:stuff|status|branch|branches|repo|repository|merge|diff|log|bush|hub)\\b)");
    private static final Pattern DIGIT_RUN = Pattern.compile("[0-9][0-9 -]{11,22}[0-9]");
    private static final Pattern SECRET_SAID = Pattern.compile(
        "(?i)\\b(password|passwd|passphrase|passcode|token|secret|api[ _-]?key|pin)(\\s*[:=]\\s*)(\\S+)");

    static String gitSure(String heard) { return GIT_SURE.matcher(heard).replaceAll("git"); }

    /** The reading with "git", or "" when nothing in the text could be it. */
    static String gitMaybe(String text) {
        String t = GIT_MAYBE.matcher(text).replaceAll("git").replace("git bush", "git push").replace("git hub", "github");
        return t.equals(text) ? "" : t;
    }

    /** Applies the certain corrections to a spoken note, in place, unless the user has undone one like it (LC06). */
    static void correctSpoken(Map<String, Object> n, Learned learned) {
        String heard = String.valueOf(n.get("text"));
        String fixed = gitSure(heard);
        try {
            if (fixed.equals(heard) || learned.leftAsHeard(heard)) return;
        } catch (java.io.IOException e) { /* learned words unreadable: the certain correction still stands */ }
        n.put("text", fixed);
        n.put("heardAs", heard);
    }

    static Map<String, Object> typed(String text, String home) {
        Map<String, Object> m = new LinkedHashMap<>();
        m.put("kind", "NARRATION");
        m.put("afterStep", 0);
        m.put("text", clean(text, home));
        m.put("class", "NOTE");
        m.put("taughtBy", TYPED);
        return m;
    }

    /** dev13: the reading to offer for a spoken note: learned phrases first, then "git"; "" for none. */
    static String maybe(Map<String, Object> n, Learned learned) { return maybe(n, learned, true); }

    /** looseGit false (the teach window for web pages, dev14): the guesses before "stuff", "status" and the like are
     *  left out. On a web page "we get stuff delivered" is ordinary speech, and one button carries the whole offer. */
    static String maybe(Map<String, Object> n, Learned learned, boolean looseGit) {
        if (TYPED.equals(n.get("taughtBy")) || CORRECTED.equals(n.get("taughtBy"))) return "";
        String text = String.valueOf(n.get("text"));
        String t = text;
        try {
            t = learned.offer(text);
            if (!learned.leftAsHeard(text)) t = gitSure(t); // dev14: the teach window never applies these itself (WN02)
        } catch (java.io.IOException e) { /* no learned offer */ }
        String g = looseGit ? gitMaybe(t) : "";
        if (!g.isEmpty()) t = g;
        return t.equals(text) ? "" : t;
    }

    /** dev13 (LC01): learns from the first correction of a spoken note; call before edit. Returns phrases learned. */
    static int learn(Map<String, Object> n, String text, String home, Learned learned) throws java.io.IOException {
        if (TYPED.equals(n.get("taughtBy")) || CORRECTED.equals(n.get("taughtBy")) || !"NARRATION".equals(n.get("kind"))) return 0;
        String now = clean(text, home);
        if (n.get("heardAs") != null && Learned.differences(String.valueOf(n.get("heardAs")), now).isEmpty()) {
            learned.keepAsHeard(String.valueOf(n.get("heardAs")), String.valueOf(n.get("text")));
            return 0;
        }
        return learned.learn(String.valueOf(n.get("text")), now);
    }

    /** The user's own correction of a note. */
    static void edit(Map<String, Object> n, String text, String home) {
        n.put("text", clean(text, home));
        n.remove("lowConfidence");
        n.remove("heardAs");
        if (!TYPED.equals(n.get("taughtBy"))) n.put("taughtBy", CORRECTED);
    }

    /** Typed text as the user wrote it, one line, 500 characters, home as ~, credentials and card numbers masked. */
    static String clean(String text, String home) {
        String t = CommandRules.generaliseHome(text.replaceAll("[\\r\\n\\t]+", " ").strip(), home);
        if (t.length() > 500) t = t.substring(0, 500);
        t = SECRET_SAID.matcher(t).replaceAll("$1$2<SECRET>");
        Matcher d = DIGIT_RUN.matcher(t);
        t = d.replaceAll(r -> CaptureRules.looksLikeCardOrAccount(r.group()) ? "<SECRET>" : Matcher.quoteReplacement(r.group()));
        List<String> out = new ArrayList<>();
        for (String w : t.split(" ", -1)) {
            String bare = w.replaceAll("^[\"'(\\[]+|[\"')\\].,;:!?]+$", "");
            out.add(!bare.isEmpty() && CommandRules.looksLikeCredential(bare) ? w.replace(bare, "<SECRET>") : w);
        }
        return String.join(" ", out);
    }
}
