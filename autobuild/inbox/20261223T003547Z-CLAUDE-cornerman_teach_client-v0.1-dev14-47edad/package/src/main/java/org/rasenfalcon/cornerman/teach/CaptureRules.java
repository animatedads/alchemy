/* Cornerman Teach client. Architecture: Tom Dyer. Coding: Claude (Opus 5.5), 19 Dec 2026. */
package org.rasenfalcon.cornerman.teach;

import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.TreeSet;
import java.util.regex.Pattern;

/**
 * The client's capture rules (sphere cornerman-teach: ct.capture, ct.terminal; sealed TT01-TT27).
 * These decide what the client is allowed to record at all. Everything here is deliberately
 * conservative: a wrong NEVER costs the user one click in review; a wrong CONSTANT leaks data.
 * Classification beyond this (Full Nelson scrub, policy, seal) is Cornerman's, in ooRexx.
 */
public final class CaptureRules {
    private CaptureRules() {}

    public enum ValueClass { CONSTANT, PROFILE, ASK, NEVER, CONFIRM }

    /** Result of classifying one form field the user touched while teaching. */
    public record FieldCapture(ValueClass valueClass, String value, List<String> flags) {
        public Map<String, Object> toMap() {
            Map<String, Object> m = new LinkedHashMap<>();
            m.put("class", valueClass.name());
            if (value != null) m.put("value", value);
            if (!flags.isEmpty()) m.put("flags", new ArrayList<Object>(flags));
            return m;
        }
    }

    private static final Pattern SECRET_NAME = Pattern.compile(
        "(pass(word|wd|code|phrase)?|pwd|otp|one.?time|2fa|mfa|totp|verification.?code|security.?code|"
        + "cvv|cvc|csc|card.?(number|no)|cc.?num|iban|sort.?code|account.?number|routing|\\bpin\\b|secret|token|api.?key)",
        Pattern.CASE_INSENSITIVE);
    private static final Pattern DIGITS = Pattern.compile("[0-9][0-9 -]{11,22}[0-9]");
    private static final Pattern IBAN = Pattern.compile("[A-Z]{2}[0-9]{2}[A-Z0-9 ]{11,30}");

    /**
     * Classifies a field. Keys read from {@code f}: tag, type, autocomplete, name, id, label, value, keep.
     * The value is only ever returned for CONSTANT; every other class drops it here, in the client.
     */
    public static FieldCapture classifyField(Map<String, Object> f) {
        String tag = lower(f.get("tag"));
        String type = lower(f.get("type"));
        String ac = lower(f.get("autocomplete"));
        String words = str(f.get("name")) + " " + str(f.get("id")) + " " + str(f.get("label"));
        String value = f.get("value") == null ? null : String.valueOf(f.get("value"));
        boolean keep = Boolean.TRUE.equals(f.get("keep"));
        List<String> flags = new ArrayList<>();

        if (type.equals("password") || ac.contains("one-time-code") || ac.startsWith("cc-") || ac.contains(" cc-")
                || ac.contains("current-password") || ac.contains("new-password")) {
            flags.add("SECRET_FIELD");
            return new FieldCapture(ValueClass.NEVER, null, flags);
        }
        if (SECRET_NAME.matcher(words).find()) {
            flags.add("SECRET_NAME");
            return new FieldCapture(ValueClass.NEVER, null, flags);
        }
        if (value != null && looksLikeCardOrAccount(value)) {
            flags.add("CARD_OR_ACCOUNT_SHAPED");
            return new FieldCapture(ValueClass.NEVER, null, flags);
        }
        if (type.equals("submit") || type.equals("button") || type.equals("image") || type.equals("reset")) {
            return new FieldCapture(ValueClass.CONFIRM, null, flags);
        }
        if (tag.equals("select") || type.equals("radio") || type.equals("checkbox")) {
            return new FieldCapture(ValueClass.CONSTANT, value, flags);
        }
        // free text: nothing kept unless the user ticked keep-this-value (TT01)
        if (keep && value != null) {
            if (CommandRules.looksLikeCredential(value)) {
                flags.add("CREDENTIAL_SHAPED");
                return new FieldCapture(ValueClass.NEVER, null, flags);
            }
            flags.add("KEPT_BY_USER");
            return new FieldCapture(ValueClass.CONSTANT, value, flags);
        }
        return new FieldCapture(ValueClass.ASK, null, flags);
    }

    private static final Pattern CONFIRM_WORDS = Pattern.compile(
        "\\b(submit|send|pay|buy|purchase|order|checkout|check out|confirm|accept|agree|delete|remove|"
        + "sign up|register|transfer|book|publish|post|apply)\\b", Pattern.CASE_INSENSITIVE);

    /** True when clicking this control would submit, send, pay, accept or delete (TT04). */
    public static boolean isConfirmAction(Map<String, Object> el) {
        String tag = lower(el.get("tag"));
        String type = lower(el.get("type"));
        if (type.equals("submit") || type.equals("image")) return true;
        if (tag.equals("button") && (type.isEmpty() || type.equals("submit")) && Boolean.TRUE.equals(el.get("inForm"))) return true;
        String text = str(el.get("text")) + " " + str(el.get("label")) + " " + str(el.get("value"));
        return CONFIRM_WORDS.matcher(text).find();
    }

    static boolean looksLikeCardOrAccount(String v) {
        String t = v.trim();
        if (DIGITS.matcher(t).matches()) {
            String d = t.replaceAll("[ -]", "");
            if (d.length() >= 13 && d.length() <= 19 && luhn(d)) return true;
        }
        return IBAN.matcher(t.toUpperCase(Locale.ROOT)).matches();
    }

    static boolean luhn(String d) {
        int sum = 0;
        boolean dbl = false;
        for (int i = d.length() - 1; i >= 0; i--) {
            int n = d.charAt(i) - '0';
            if (dbl) { n *= 2; if (n > 9) n -= 9; }
            sum += n;
            dbl = !dbl;
        }
        return sum % 10 == 0;
    }

    /** Page text kept in a lesson is marked PAGE-DERIVED (TT03); Cornerman runs POLICY_INSTRUCTION on it. */
    public static Map<String, Object> pageText(String text) {
        Map<String, Object> m = new LinkedHashMap<>();
        m.put("text", text);
        m.put("origin", "PAGE-DERIVED");
        if (InstructionHint.looksLikeInstruction(text)) m.put("hint", "INSTRUCTION_SHAPED");
        return m;
    }

    /** Environment: names only, never values (TT17). */
    public static List<String> environmentNames(Map<String, String> env) {
        return new ArrayList<>(new TreeSet<>(env.keySet()));
    }

    /** A first, local hint only; the authoritative check is Full Nelson's POLICY_INSTRUCTION on Cornerman. */
    static final class InstructionHint {
        private static final Pattern P = Pattern.compile(
            "(ignore (all |any )?(previous|prior|above)|disregard|you are (an? )?(ai|assistant|agent|model)|"
            + "system prompt|instructions? (for|to) (the )?(ai|assistant|agent|model)|"
            + "(assistant|agent|ai)s? (must|should)\\b)", Pattern.CASE_INSENSITIVE);

        static boolean looksLikeInstruction(String s) { return s != null && P.matcher(s).find(); }
    }

    static String str(Object o) { return o == null ? "" : String.valueOf(o); }

    static String lower(Object o) { return str(o).toLowerCase(Locale.ROOT); }
}
