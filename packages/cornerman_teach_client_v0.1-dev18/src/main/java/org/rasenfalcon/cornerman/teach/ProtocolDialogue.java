/* Cornerman Teach client. Architecture: Tom Dyer. Coding: Claude (Opus 5.5), 19 Dec 2026. */
package org.rasenfalcon.cornerman.teach;

import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * A taught network dialogue (PROTOCOL lesson): send/expect pairs with the server's greeting
 * kept as known state. Terminal Machine's secret rule applies: authentication never reaches
 * a record. An AUTH or AUTHENTICATE line, and every client line after it while the server
 * is still answering with a continuation (SMTP 334, IMAP "+"), is &lt;SECRET&gt; (TT16).
 */
public final class ProtocolDialogue {
    private final boolean windows;
    private final List<Map<String, Object>> lines = new ArrayList<>();
    private String banner;
    private boolean inAuth;

    public ProtocolDialogue(boolean windows) { this.windows = windows; }

    public void server(String line) {
        if (banner == null) banner = line;
        String t = line.strip();
        if (inAuth && !(t.startsWith("334") || t.startsWith("+ ") || t.equals("+"))) inAuth = false;
        Map<String, Object> m = new LinkedHashMap<>();
        m.put("dir", "EXPECT");
        m.put("text", line);
        lines.add(m);
    }

    public void client(String line) {
        Map<String, Object> m = CommandRules.protocolClientLine(line, windows);
        String t = line.strip().toUpperCase(java.util.Locale.ROOT);
        String verb = t.contains(" ") ? t.substring(0, t.indexOf(' ')) : t;
        String second = t.contains(" ") ? t.substring(t.indexOf(' ') + 1).split(" ", 2)[0] : "";
        if (verb.equals("AUTH") || verb.equals("AUTHENTICATE") || second.equals("AUTHENTICATE")) {
            inAuth = true;
        } else if (inAuth) {
            m.put("text", "<SECRET>");
            m.put("class", CaptureRules.ValueClass.NEVER.name());
        }
        lines.add(m);
    }

    public Map<String, Object> toLesson(String host, int port) {
        Map<String, Object> m = new LinkedHashMap<>();
        m.put("kind", "PROTOCOL");
        m.put("host", host);
        m.put("port", port);
        m.put("banner", banner);
        m.put("lines", new ArrayList<Object>(lines));
        return m;
    }
}
