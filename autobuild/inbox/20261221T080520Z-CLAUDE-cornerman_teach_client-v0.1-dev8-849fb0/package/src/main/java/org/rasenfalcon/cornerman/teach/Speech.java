/* Cornerman Teach client. Architecture: Tom Dyer. Coding: Claude (Opus 5.5), 19 Dec 2026. */
package org.rasenfalcon.cornerman.teach;

import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Set;
import java.util.function.BooleanSupplier;
import java.util.function.IntSupplier;
import java.util.function.Supplier;

/**
 * Optional speech-to-text narration (sphere cornerman-teach, ct.speech; sealed TT21-TT27).
 * Off by default (TT21). Push-to-talk by default (TT22). Audio frames reach a recogniser only
 * while the gate is open; they live in memory only and are never written or sent (TT23). The gate
 * shuts while a secret field has focus or terminal echo is off (TT24). "this is secret" and the
 * mute key drop the utterance (TT25). Narration is notes, never a field value, and long spoken
 * numbers are masked (TT26). Commands come from a separate, restricted grammar (TT27).
 */
public final class Speech {
    public enum Mode { PUSH_TO_TALK, OPEN_MIC }

    /** Spoken command phrases; both spellings of summarise, since the model is US English. */
    public static final List<String> PHRASES = List.of("start teaching", "stop teaching", "interested in this",
        "check this", "summarise this", "summarize this", "never do this here", "this is secret", "mute");

    /** What the rest of the client does with what is heard. */
    public interface Listener {
        void command(String command);

        void narration(Map<String, Object> note);
    }

    static final double COMMAND_CONFIDENCE = 0.6;
    static final double LOW_CONFIDENCE = 0.5;

    private final Recogniser free;
    private final Recogniser commands;
    private final Listener listener;
    private final IntSupplier stepCount;
    private volatile boolean enabled;
    private volatile Mode mode = Mode.PUSH_TO_TALK;
    private volatile boolean pttHeld;
    private volatile boolean muted;
    private volatile BooleanSupplier secretFocus = () -> false;
    private volatile Supplier<EchoProbe.State> echo = () -> EchoProbe.State.UNKNOWN;
    private boolean open;
    private long framesHeard;
    private long framesDropped;

    public Speech(Recogniser free, Recogniser commands, Listener listener, IntSupplier stepCount) {
        this.free = free;
        this.commands = commands;
        this.listener = listener;
        this.stepCount = stepCount;
    }

    public boolean enabled() { return enabled; }

    public Mode mode() { return mode; }

    public boolean muted() { return muted; }

    public synchronized void setEnabled(boolean on) { if (!on) endUtterance(true); enabled = on; }

    public synchronized void setMode(Mode m) { endUtterance(true); mode = m; }

    public synchronized void setMuted(boolean m) { if (m) endUtterance(true); muted = m; }

    public void secretFocus(BooleanSupplier s) { secretFocus = s; }

    public void echo(Supplier<EchoProbe.State> e) { echo = e; }

    public synchronized long framesHeard() { return framesHeard; }

    public synchronized long framesDropped() { return framesDropped; }

    /** Push-to-talk key or button: down opens the gate, up ends the utterance. */
    public synchronized void ptt(boolean down) {
        pttHeld = down;
        if (!down) endUtterance(false);
    }

    public boolean secretNow() {
        return secretFocus.getAsBoolean() || echo.get() == EchoProbe.State.OFF;
    }

    public boolean gateOpen() {
        return enabled && !muted && !secretNow() && (mode == Mode.OPEN_MIC || pttHeld);
    }

    /** One chunk of 16 kHz 16-bit mono PCM from the microphone. */
    public synchronized void feed(byte[] pcm, int len) {
        if (!gateOpen()) {
            framesDropped++;
            if (open) endUtterance(secretNow()); // closed by a secret field or echo-off: drop what was said
            return;
        }
        open = true;
        framesHeard++;
        Recogniser.Utterance c = commands.accept(pcm, len);
        Recogniser.Utterance f = free.accept(pcm, len);
        if (c != null || f != null) handle(c, f);
    }

    private void endUtterance(boolean drop) {
        if (!open) return;
        open = false;
        Recogniser.Utterance c = commands.flush();
        Recogniser.Utterance f = free.flush();
        if (!drop) handle(c, f);
    }

    private void handle(Recogniser.Utterance c, Recogniser.Utterance f) {
        String cmd = command(c);
        String text = f == null ? "" : f.text();
        boolean secret = "this is secret".equals(cmd) || "mute".equals(cmd) || mentionsSecret(text);
        if (cmd != null) {
            if ("mute".equals(cmd)) muted = true;
            listener.command(cmd.replace("summarize", "summarise"));
        }
        if (secret || text.isEmpty() || (cmd != null && cmd.equals(text))) return;
        listener.narration(note(f, stepCount.getAsInt()));
    }

    static boolean mentionsSecret(String text) {
        String t = " " + text.toLowerCase(Locale.ROOT) + " ";
        return t.contains(" this is secret ") || t.contains(" this is a secret ");
    }

    /** The command in a grammar utterance, if it is one phrase heard with enough confidence. */
    static String command(Recogniser.Utterance c) {
        if (c == null || c.text().isEmpty() || !PHRASES.contains(c.text())) return null;
        if (c.words().isEmpty()) return c.text();
        double sum = 0;
        for (Recogniser.Word w : c.words()) sum += w.conf();
        return sum / c.words().size() >= COMMAND_CONFIDENCE ? c.text() : null;
    }

    private static final Set<String> NUMBER_WORDS = Set.of("zero", "oh", "one", "two", "three", "four", "five", "six", "seven",
        "eight", "nine", "ten", "eleven", "twelve", "thirteen", "fourteen", "fifteen", "sixteen", "seventeen", "eighteen",
        "nineteen", "twenty", "thirty", "forty", "fifty", "sixty", "seventy", "eighty", "ninety", "hundred", "thousand",
        "double", "triple", "and");
    /** What a recogniser writes when it mishears a digit: measured on synthetic voices (to, free, well, ...). */
    private static final Set<String> SOUNDALIKES = Set.of("o", "to", "too", "for", "fore", "free", "tree", "won", "ate",
        "sicks", "nein", "well", "the", "a");
    private static final Set<String> SENSITIVE = Set.of("card", "account", "pin", "password", "passcode", "code", "cvv",
        "iban", "sort", "security", "number", "phone", "mobile", "passport", "licence", "license");

    static boolean numberish(String w, boolean loose) {
        return NUMBER_WORDS.contains(w) || w.matches("\\d+") || (loose && SOUNDALIKES.contains(w));
    }

    /**
     * Masks spoken numbers (TT26). Two rules, because a recogniser mishears digits as ordinary words
     * ("four one one one" came back as "four well well well"): (1) four or more number words or digits
     * in a row become &lt;NUMBER&gt;; (2) after a sensitive word (card, account, pin, code, number, ...),
     * if two or more number or sound-alike words follow, everything from the first of them to the
     * end of the utterance becomes &lt;SECRET&gt;.
     */
    static String maskNumbers(String text) {
        String[] w = text.toLowerCase(Locale.ROOT).split("\\s+");
        int cut = -1;
        for (int i = 0; i < w.length && cut < 0; i++) {
            if (!SENSITIVE.contains(w[i])) continue;
            int count = 0, first = -1;
            for (int j = i + 1; j < w.length; j++) {
                if (numberish(w[j], true) && !w[j].equals("and") && !w[j].equals("the") && !w[j].equals("a")) {
                    if (first < 0) first = j;
                    count++;
                }
            }
            if (count >= 2) cut = first;
        }
        List<String> out = new ArrayList<>();
        int end = cut < 0 ? w.length : cut;
        int i = 0;
        while (i < end) {
            int j = i;
            int numeric = 0;
            while (j < end && numberish(w[j], false)) {
                if (!w[j].equals("and")) numeric += w[j].matches("\\d+") ? w[j].length() : 1;
                j++;
            }
            if (numeric >= 4) {
                out.add("<NUMBER>");
                i = j;
            } else {
                out.add(w[i]);
                i++;
            }
        }
        if (cut >= 0) out.add("<SECRET>");
        return String.join(" ", out);
    }

    /** A narration note: text only, class NOTE, never CONSTANT (TT26). */
    static Map<String, Object> note(Recogniser.Utterance f, int afterStep) {
        Map<String, Object> m = new LinkedHashMap<>();
        m.put("kind", "NARRATION");
        m.put("afterStep", afterStep);
        m.put("text", maskNumbers(f.text()));
        m.put("class", "NOTE");
        m.put("taughtBy", "stated-by-user (spoken)");
        List<Object> low = new ArrayList<>();
        String masked = String.valueOf(m.get("text"));
        for (Recogniser.Word w : f.words()) {
            if (w.conf() < LOW_CONFIDENCE && !numberish(w.text(), true) && masked.contains(w.text())) low.add(w.text());
        }
        if (!low.isEmpty()) m.put("lowConfidence", low);
        return m;
    }
}
