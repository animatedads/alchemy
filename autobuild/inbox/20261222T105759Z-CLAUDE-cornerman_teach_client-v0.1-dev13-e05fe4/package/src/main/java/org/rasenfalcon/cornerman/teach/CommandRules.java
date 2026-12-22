/* Cornerman Teach client. Architecture: Tom Dyer. Coding: Claude (Opus 5.5), 19 Dec 2026. */
package org.rasenfalcon.cornerman.teach;

import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.regex.Pattern;

/**
 * Rules for commands taught in Teach Terminal (sphere cornerman-teach, ct.terminal).
 * A taught COMMAND becomes a Scotty Computer learned job (argv, cwd, timeout, pins, shell=False),
 * so a line that needs a shell (pipes, redirection, substitution) is REFERENCE text, never a job,
 * unless the user saves it as a pinned script (TT19).
 */
public final class CommandRules {
    private CommandRules() {}

    /** Splits a command line the way a POSIX shell would for simple words; quotes are honoured. */
    public static List<String> argv(String line) {
        List<String> out = new ArrayList<>();
        StringBuilder cur = new StringBuilder();
        boolean in = false;
        char q = 0;
        for (int i = 0; i < line.length(); i++) {
            char c = line.charAt(i);
            if (q != 0) {
                if (c == q) q = 0;
                else if (c == '\\' && q == '"' && i + 1 < line.length()) cur.append(line.charAt(++i));
                else cur.append(c);
                in = true;
            } else if (c == '\'' || c == '"') {
                q = c;
                in = true;
            } else if (c == '\\' && i + 1 < line.length()) {
                cur.append(line.charAt(++i));
                in = true;
            } else if (Character.isWhitespace(c)) {
                if (in) { out.add(cur.toString()); cur.setLength(0); in = false; }
            } else {
                cur.append(c);
                in = true;
            }
        }
        if (in) out.add(cur.toString());
        return out;
    }

    /** True if the line uses shell syntax outside quotes: | ; & > < $( ` (TT19). */
    public static boolean needsShell(String line) {
        char q = 0;
        for (int i = 0; i < line.length(); i++) {
            char c = line.charAt(i);
            if (q != 0) {
                if (c == q) q = 0;
                else if (q == '"' && (c == '`' || (c == '$' && i + 1 < line.length() && line.charAt(i + 1) == '('))) return true;
                continue;
            }
            if (c == '\'' || c == '"') { q = c; continue; }
            if (c == '\\') { i++; continue; }
            if ("|;&><`".indexOf(c) >= 0) return true;
            if (c == '$' && i + 1 < line.length() && line.charAt(i + 1) == '(') return true;
        }
        return false;
    }

    /** $HOME (or %USERPROFILE%) becomes ~ so a lesson does not carry the user's account name. */
    public static String generaliseHome(String text, String home) {
        if (home == null || home.isEmpty() || text == null) return text;
        String h = home.endsWith("/") || home.endsWith("\\") ? home.substring(0, home.length() - 1) : home;
        return text.replace(h, "~");
    }

    private static final Pattern CRED_PREFIX = Pattern.compile(
        "^(ghp_|gho_|ghs_|github_pat_|glpat-|sk-|sk_live_|rk_live_|xox[abpr]-|AKIA|ASIA|AIza|ya29\\.|eyJ)");
    private static final Pattern CRED_OPTION = Pattern.compile(
        "^-{1,2}(password|passwd|pass|pw|token|secret|api[-_]?key|apikey|auth|access[-_]?key|private[-_]?key)(=.*)?$",
        Pattern.CASE_INSENSITIVE);
    private static final Pattern URL_USERINFO = Pattern.compile("^[a-z][a-z0-9+.-]*://[^/@\\s:]+:[^/@\\s]+@", Pattern.CASE_INSENSITIVE);
    private static final Pattern LONG_RANDOM = Pattern.compile("^[A-Za-z0-9+/=_\\-]{24,}$");

    /** A token-shaped argument: a known key prefix, user:pass@ in a URL, or a long random-looking run. */
    public static boolean looksLikeCredential(String arg) {
        if (arg == null) return false;
        String a = arg.contains("=") && arg.startsWith("-") ? arg.substring(arg.indexOf('=') + 1) : arg;
        if (CRED_PREFIX.matcher(a).find()) return true;
        if (URL_USERINFO.matcher(a).find()) return true;
        if (LONG_RANDOM.matcher(a).matches()) {
            boolean upper = false, lower = false, digit = false;
            for (char c : a.toCharArray()) {
                if (Character.isUpperCase(c)) upper = true;
                else if (Character.isLowerCase(c)) lower = true;
                else if (Character.isDigit(c)) digit = true;
            }
            int kinds = (upper ? 1 : 0) + (lower ? 1 : 0) + (digit ? 1 : 0);
            return kinds >= 2 && !a.contains("/") || kinds == 3;
        }
        return false;
    }

    /**
     * Value class for each argument. An argument following a credential option, or itself
     * credential-shaped, is NEVER and flagged; the user must keep it NEVER or make it ASK.
     */
    public static List<Map<String, Object>> classifyArgs(List<String> argv) {
        List<Map<String, Object>> out = new ArrayList<>();
        boolean nextSecret = false;
        boolean ldap = !argv.isEmpty() && argv.get(0).matches("(.*/)?ldap(search|modify|add|delete|passwd|whoami|compare|modrdn)(\\.exe)?");
        for (String a : argv) {
            Map<String, Object> m = new LinkedHashMap<>();
            boolean opt = CRED_OPTION.matcher(a).matches();
            if (nextSecret || looksLikeCredential(a) || (opt && a.contains("="))) {
                if (opt && a.contains("=")) m.put("arg", a.substring(0, a.indexOf('=') + 1) + "<SECRET>");
                else m.put("arg", "<SECRET>");
                m.put("class", CaptureRules.ValueClass.NEVER.name());
                m.put("flags", List.of("CREDENTIAL_SHAPED"));
                nextSecret = false;
            } else {
                m.put("arg", a);
                m.put("class", CaptureRules.ValueClass.CONSTANT.name());
                nextSecret = opt || (ldap && a.equals("-w"));
            }
            out.add(m);
        }
        return out;
    }

    private static final String SYS = "(/etc|/usr|/bin|/sbin|/boot|/lib|/lib64|/var/lib|/opt|C:\\\\Windows|C:\\\\Program Files)";
    private static final Pattern[] DANGER = {
        Pattern.compile("(^|[;&|]\\s*|sudo\\s+)rm\\s+(-[a-zA-Z]*[rR][a-zA-Z]*|--recursive)\\b"),
        Pattern.compile("\\b(chmod|chown|chgrp)\\s+(-[a-zA-Z]*R[a-zA-Z]*|--recursive)\\b"),
        Pattern.compile("(^|[;&|]\\s*|sudo\\s+)dd\\s"),
        Pattern.compile("\\bmkfs(\\.[a-z0-9]+)?\\b"),
        Pattern.compile("\\b(fdisk|parted|wipefs|shred)\\b"),
        Pattern.compile("\\b(iptables|ip6tables|nft|ufw|firewall-cmd)\\b"),
        Pattern.compile("netsh\\s+(adv)?firewall", Pattern.CASE_INSENSITIVE),
        Pattern.compile("\\b(curl|wget|iwr|Invoke-WebRequest)\\b[^|]*\\|\\s*(sudo\\s+)?(ba|z|da)?sh\\b"),
        Pattern.compile("\\|\\s*(iex|Invoke-Expression)\\b", Pattern.CASE_INSENSITIVE),
        Pattern.compile("Remove-Item\\b.*-Recurse", Pattern.CASE_INSENSITIVE),
        Pattern.compile("\\b(format|diskpart)\\b", Pattern.CASE_INSENSITIVE),
        Pattern.compile(">\\s*" + SYS),
        Pattern.compile("\\b(cp|mv|install|tee|ln)\\b[^;&|]*\\s" + SYS + "(/|\\\\|\\s|$)"),
    };
    private static final String[] DANGER_NAMES = {
        "RECURSIVE_DELETE", "RECURSIVE_PERMISSION_CHANGE", "RAW_DISK_WRITE", "MAKE_FILESYSTEM", "PARTITION_OR_WIPE",
        "FIREWALL_CHANGE", "FIREWALL_CHANGE", "DOWNLOAD_PIPED_TO_SHELL", "DOWNLOAD_PIPED_TO_SHELL", "RECURSIVE_DELETE",
        "FORMAT_DISK", "OVERWRITE_SYSTEM_PATH", "OVERWRITE_SYSTEM_PATH",
    };

    /** free-coder effect flags; any flag makes the step CONFIRM with rehearse-first (TT18). */
    public static List<String> dangerFlags(String line) {
        List<String> out = new ArrayList<>();
        for (int i = 0; i < DANGER.length; i++) {
            if (DANGER[i].matcher(line).find() && !out.contains(DANGER_NAMES[i])) out.add(DANGER_NAMES[i]);
        }
        return out;
    }

    private static final Pattern PROTOCOL_SECRET = Pattern.compile(
        "^\\s*(\\S+\\s+)?(AUTH|AUTHENTICATE|LOGIN|PASS|PASSWORD)\\b",
        Pattern.CASE_INSENSITIVE);

    /**
     * A line the client sent in a PROTOCOL dialogue. Auth lines become &lt;SECRET&gt; (TT16).
     * On Windows there is no echo flag through ConPTY, so every client line is ASK until the user marks it.
     */
    public static Map<String, Object> protocolClientLine(String line, boolean windows) {
        Map<String, Object> m = new LinkedHashMap<>();
        m.put("dir", "SEND");
        if (PROTOCOL_SECRET.matcher(line).find()) {
            m.put("text", "<SECRET>");
            m.put("class", CaptureRules.ValueClass.NEVER.name());
        } else if (windows) {
            m.put("text", line);
            m.put("class", CaptureRules.ValueClass.ASK.name());
        } else {
            m.put("text", line);
            m.put("class", CaptureRules.ValueClass.CONSTANT.name());
        }
        return m;
    }

    public static Map<String, Object> commandStep(String line, String cwd, int exit, long millis,
                                                  long outLen, String outSha256, String keptOutput, String home) {
        return commandStep(line, cwd, null, exit, millis, outLen, outSha256, keptOutput, home);
    }

    /** Builds one recorded command step. Output is never kept unless keepOutput (T4). */
    public static Map<String, Object> commandStep(String line, String cwd, String cwdAfter, int exit, long millis,
                                                  long outLen, String outSha256, String keptOutput, String home) {
        String l = generaliseHome(line, home);
        Map<String, Object> m = new LinkedHashMap<>();
        m.put("kind", "COMMAND");
        m.put("cwd", generaliseHome(cwd, home));
        if (cwdAfter != null && !cwdAfter.isEmpty() && !cwdAfter.equals(cwd)) m.put("cwdAfter", generaliseHome(cwdAfter, home));
        List<String> danger = dangerFlags(l);
        boolean shell = needsShell(l);
        if (shell) {
            m.put("form", "REFERENCE");
            m.put("note", "needs a shell; save as a pinned script to make it a Computer job");
            List<String> masked = new ArrayList<>();
            for (Map<String, Object> a : classifyArgs(argv(l))) masked.add(String.valueOf(a.get("arg")));
            m.put("text", String.join(" ", masked));
        } else {
            m.put("form", "JOB");
            m.put("argv", new ArrayList<Object>(classifyArgs(argv(l))));
        }
        m.put("exit", exit == Integer.MIN_VALUE ? "UNKNOWN" : (Object) Integer.valueOf(exit));
        m.put("millis", millis);
        m.put("outputBytes", outLen);
        m.put("outputSha256", outSha256);
        if (keptOutput != null) m.put("output", generaliseHome(keptOutput, home));
        if (!danger.isEmpty()) {
            m.put("class", CaptureRules.ValueClass.CONFIRM.name());
            m.put("flags", new ArrayList<Object>(danger));
            m.put("rehearse", "rehearse-first");
        }
        return m;
    }

    static String lower(String s) { return s == null ? "" : s.toLowerCase(Locale.ROOT); }
}
