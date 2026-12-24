/* Cornerman Teach client. Architecture: Tom Dyer. Coding: Claude (Opus 5.5), 19 Dec 2026. */
package org.rasenfalcon.cornerman.teach;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.util.ArrayList;
import java.util.Base64;
import java.util.HexFormat;
import java.util.List;
import java.util.Map;

/**
 * Reads the terminal's output stream, takes out the prompt marks the shell emits in this session
 * only, and turns each finished command into a step while Teach is on.
 *
 * Marks (OSC 6973, private to Cornerman Teach):
 *   ESC ] 6973;cmstart BEL                          emitted by bash PS0 just before a command runs
 *   ESC ] 6973;cmteach;EXIT;B64(cwd);B64(hist) BEL  emitted at each prompt
 * hist is "N  command" from the shell's own history, so the command line is the shell's record of
 * what ran, not a scrape of the screen. Keystrokes are never recorded: input typed into a running
 * program (a sudo or ssh password, read -s) never appears in a step (TT15).
 */
public final class TerminalRecorder {
    static final String OSC = "\u001b]6973;";
    static final char BEL = '\u0007';
    static final int KEEP_LIMIT = 64 * 1024;

    private final String home;
    private final List<Map<String, Object>> steps = new ArrayList<>();
    private final StringBuilder pending = new StringBuilder();
    private volatile boolean teaching;
    private volatile boolean keepOutput;
    private boolean running;
    private long started;
    private long outLen;
    private MessageDigest sha;
    private StringBuilder kept;
    private long lastHist = -1;
    // dev9: what the recorder saw, so the page can say why nothing was recorded instead of saving 0 steps silently
    private int prompts;          // cmteach marks: the shell's prompt hook is working
    private int commands;         // commands that ran (cmstart then cmteach)
    private int offWhileRan;      // commands that ran while recording was off
    private int noHistory;        // commands whose line the shell's history did not give
    private long firstOutput;     // when the shell first printed anything (ms)
    private volatile String cwd = ""; // dev10: the shell's folder at its last prompt, recording or not

    public TerminalRecorder(String home) { this.home = home; }

    public void setTeaching(boolean on) { teaching = on; }

    public void setKeepOutput(boolean on) { keepOutput = on; }

    public boolean teaching() { return teaching; }

    public synchronized List<Map<String, Object>> steps() { return new ArrayList<>(steps); }

    /** dev10: the shell's current folder as of its last prompt ("" before the first prompt). */
    public String cwd() { return cwd; }

    /** dev9: counts for the page (state message "diag"). */
    public synchronized Map<String, Object> diag() {
        Map<String, Object> d = new java.util.LinkedHashMap<>();
        d.put("prompts", prompts);
        d.put("commands", commands);
        d.put("recorded", steps.size());
        d.put("offWhileRan", offWhileRan);
        d.put("noHistory", noHistory);
        return d;
    }

    /** dev9: one plain reason why commands that ran were not recorded, or "" when there is none. */
    public synchronized String whyNotRecorded() {
        if (prompts == 0 && (firstOutput == 0 || System.currentTimeMillis() - firstOutput < 3000)) return ""; // still starting
        if (prompts == 0) return "Teach's prompt hook never ran in this shell, so no command could be recorded. Something in ~/.bashrc or a prompt framework replaced PROMPT_COMMAND (HOOK_MISSING).";
        if (noHistory > 0) return noHistory + (noHistory == 1 ? " command" : " commands") + " ran but the shell's history did not give the command line (HISTSIZE, HISTIGNORE or history turned off after start-up) (NO_HISTORY).";
        if (offWhileRan > 0) return offWhileRan + (offWhileRan == 1 ? " command" : " commands") + " ran while recording was off. Press Start teaching before the commands (RECORDING_OFF).";
        return "";
    }

    /** Feeds raw output; returns the same text with Teach marks removed, for display. */
    public synchronized String feed(String chunk) {
        if (firstOutput == 0 && !chunk.isEmpty()) firstOutput = System.currentTimeMillis();
        pending.append(chunk);
        StringBuilder display = new StringBuilder();
        while (true) {
            int at = pending.indexOf(OSC);
            if (at < 0) {
                // keep a possible partial ESC ] 6 9 7 3 ; at the end for the next chunk
                int keep = partialPrefix(pending);
                String text = pending.substring(0, pending.length() - keep);
                count(text);
                display.append(text);
                pending.delete(0, pending.length() - keep);
                return display.toString();
            }
            int end = pending.indexOf(String.valueOf(BEL), at);
            String before = pending.substring(0, at);
            count(before);
            display.append(before);
            if (end < 0) {
                pending.delete(0, at);
                return display.toString();
            }
            String mark = pending.substring(at + OSC.length(), end);
            pending.delete(0, end + 1);
            onMark(mark);
        }
    }

    private static int partialPrefix(CharSequence s) {
        for (int k = Math.min(OSC.length() - 1, s.length()); k > 0; k--) {
            if (OSC.startsWith(s.subSequence(s.length() - k, s.length()).toString())) return k;
        }
        return 0;
    }

    private void count(String text) {
        if (!running || text.isEmpty()) return;
        byte[] b = text.getBytes(StandardCharsets.UTF_8);
        outLen += b.length;
        sha.update(b);
        if (kept != null && kept.length() < KEEP_LIMIT) kept.append(text, 0, Math.min(text.length(), KEEP_LIMIT - kept.length()));
    }

    private void onMark(String mark) {
        if (mark.equals("cmstart")) {
            running = true;
            started = System.currentTimeMillis();
            outLen = 0;
            try { sha = MessageDigest.getInstance("SHA-256"); } catch (Exception e) { throw new IllegalStateException(e); }
            kept = keepOutput ? new StringBuilder() : null;
            return;
        }
        if (!mark.startsWith("cmteach;")) return;
        String[] p = mark.split(";", -1);
        if (p.length < 4) return;
        prompts++;
        String from = cwd; // dev11: where the command was run; the prompt reports where it ended
        cwd = b64(p[2]);
        boolean ran = running;
        running = false;
        if (!ran) return; // a prompt with no command before it (start-up, empty Enter)
        commands++;
        int exit;
        try { exit = Integer.parseInt(p[1]); } catch (NumberFormatException e) { exit = Integer.MIN_VALUE; }
        String hist = b64(p[3]).strip();
        long num = -1;
        String cmd = hist;
        int sp = hist.indexOf(' ');
        if (sp > 0 && hist.substring(0, sp).chars().allMatch(Character::isDigit)) {
            num = Long.parseLong(hist.substring(0, sp));
            cmd = hist.substring(sp).strip();
        }
        if (num >= 0 && num == lastHist) {
            if (teaching) noHistory++; // history did not move: the line was not kept (HISTIGNORE, HISTSIZE=0)
            return;
        }
        lastHist = num;
        if (!teaching) { offWhileRan++; return; }
        if (cmd.isEmpty()) { noHistory++; return; }
        String digest = HexFormat.of().formatHex(sha.digest());
        steps.add(CommandRules.commandStep(cmd, from.isEmpty() ? cwd : from, cwd, exit, System.currentTimeMillis() - started, outLen, digest,
            kept == null ? null : kept.toString(), home));
    }

    private static String b64(String s) {
        try {
            return new String(Base64.getMimeDecoder().decode(s), StandardCharsets.UTF_8);
        } catch (IllegalArgumentException e) {
            return "";
        }
    }

    /** bash start-up lines for the Teach session only: the user's own ~/.bashrc first, then the marks. */
    public static String bashRc() { return bashRc("~/.bashrc"); }

    /** dev9: the user's start-up file is a parameter so tests can run hostile start-ups without touching ~/.bashrc. */
    static String bashRc(String userRc) {
        String q = userRc.startsWith("~/") ? userRc : "'" + userRc.replace("'", "'\\''") + "'";
        return String.join("\n",
            "[ -f " + q + " ] && . " + q,
            // dev9: the user's start-up can switch history off or filter it; the Teach session needs every line
            "HISTFILE=/dev/null",
            "HISTCONTROL=",
            "HISTIGNORE=",
            "HISTSIZE=10000",
            "set -o history",
            "__cm_teach() { local e=$?; printf '\\033]6973;cmteach;%s;%s;%s\\007' \"$e\" "
                + "\"$(builtin printf %s \"$PWD\" | base64 | tr -d '\\n')\" "
                + "\"$(HISTTIMEFORMAT= builtin history 1 | base64 | tr -d '\\n')\"; return $e; }",
            "PROMPT_COMMAND=\"__cm_teach${PROMPT_COMMAND:+;$PROMPT_COMMAND}\"",
            // keep the user's own PS0, with Teach's mark first
            "PS0=$'\\e]6973;cmstart\\a'\"${PS0}\"",
            // dev9: a prompt framework may replace PROMPT_COMMAND or PS0 on its first prompt (seen: frameworks that
            // rewrite PROMPT_COMMAND); the DEBUG trap puts Teach's hook back first before the next command, keeping
            // any trap the user had, and leaves $? alone
            "__cm_prev_debug=$(trap -p DEBUG | sed -e \"s/^trap -- '//\" -e \"s/' DEBUG$//\")",
            "__cm_guard() { case \"$PROMPT_COMMAND\" in __cm_teach*) ;; *) PROMPT_COMMAND=\"__cm_teach${PROMPT_COMMAND:+;$PROMPT_COMMAND}\" ;; esac; "
                + "case \"$PS0\" in *6973\\;cmstart*) ;; *) PS0=$'\\e]6973;cmstart\\a'\"$PS0\" ;; esac; }",
            "trap '__cm_guard; eval \"$__cm_prev_debug\"' DEBUG",
            "");
    }

    /** PowerShell prompt for Windows (decision C3, PowerShell first). PowerShell has no PS0. */
    public static String powershellProfile() {
        return String.join("\r\n",
            "function global:prompt {",
            "  $ok = $?; $e = if ($ok) { 0 } else { 1 }; if ($global:LASTEXITCODE) { $e = $global:LASTEXITCODE }",
            "  $h = Get-History -Count 1; $line = if ($h) { \"$($h.Id)  $($h.CommandLine)\" } else { '' }",
            "  $b = { param($s) [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($s)) }",
            "  \"`e]6973;cmteach;$e;$(& $b $PWD.Path);$(& $b $line)`a`e]6973;cmstart`a\" + \"PS $($PWD.Path)> \"",
            "}",
            "");
    }
}
