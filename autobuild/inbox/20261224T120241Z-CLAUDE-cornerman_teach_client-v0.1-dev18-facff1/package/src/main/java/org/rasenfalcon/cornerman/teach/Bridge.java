/* Cornerman Teach client. Architecture: Tom Dyer. Coding: Claude (Opus 5.6), 24 Dec 2026. */
package org.rasenfalcon.cornerman.teach;

import java.io.BufferedReader;
import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.io.InputStreamReader;
import java.io.OutputStream;
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.util.Base64;
import java.util.LinkedHashMap;
import java.util.Map;

/**
 * dev16 (sealed BR01-BR12, REQ-00014627): MCP over stdio for an agent on this computer, passed to the person's
 * Cornerman over HTTPS with their sign-in. The bridge adds the headers that the service asks for and the bearer,
 * renews a spent token, and turns a failure of the road into a JSON-RPC error with the same id. It decides
 * nothing: tools, rights, limits and answers are Cornerman's. It never sends a message a second time when the
 * first may have arrived; a 401 is an answer from before any work, so after a renewal the message goes again.
 */
final class Bridge {
    static final int MAX_LINE = 1 << 20;
    static final int MAX_ANSWER = 16 << 20;
    static final int CODE = -32050;
    /** One call may wait for a person's LLM provider, asked by a rule (core dev36): longer than any page. */
    static java.time.Duration most = java.time.Duration.ofMinutes(15);
    private static final String K = "io.modelcontextprotocol/";

    private final Account account;
    private final TeachLog log;
    private final java.util.Set<String> only; // empty: every tool that the account has
    private final int calls;                  // 0: no limit
    private int made;
    private OutputStream out;
    private HttpClient http;
    private String site = "";
    private String ca = "";
    private String negotiated = "";
    private volatile InputStream listening;
    private volatile Object listenId;

    Bridge(Account account, TeachLog log) { this(account, log, java.util.Set.of(), 0); }

    /** dev18 (AU01, AU02, REQ-00014829): for an agent that may use a few tools, a few times. The refusal is made here. */
    Bridge(Account account, TeachLog log, java.util.Set<String> only, int calls) {
        this.account = account;
        this.log = log;
        this.only = only;
        this.calls = calls;
    }

    void serve(InputStream in, OutputStream to) throws IOException {
        out = to;
        log.info("bridge: started");
        ByteArrayOutputStream line = new ByteArrayOutputStream();
        boolean tooLong = false;
        byte[] buf = new byte[8192];
        for (int n; (n = in.read(buf)) >= 0; ) {
            for (int i = 0; i < n; i++) {
                if (buf[i] != '\n') {
                    if (line.size() < MAX_LINE) line.write(buf[i]); else tooLong = true;
                    continue;
                }
                if (tooLong) write(error(null, -32600, "Invalid request: message over 1 MiB", null)); else handle(line.toString(StandardCharsets.UTF_8));
                line.reset();
                tooLong = false;
            }
        }
        stopListening();
        log.info("bridge: the agent closed the connection");
    }

    private synchronized void write(String message) throws IOException {
        out.write((message + "\n").getBytes(StandardCharsets.UTF_8));
        out.flush();
    }

    @SuppressWarnings("unchecked")
    private void handle(String text) throws IOException {
        if (text.isBlank()) return;
        Map<String, Object> m;
        try {
            if (!(Json.parse(text) instanceof Map<?, ?> raw)) {
                write(error(null, -32600, "Invalid request: one JSON object for each line", null));
                return;
            }
            m = (Map<String, Object>) raw;
        } catch (RuntimeException | StackOverflowError e) {
            write(error(null, -32700, "Parse error", null));
            return;
        }
        Object id = m.get("id");
        String method = m.get("method") instanceof String s ? s : "";
        Map<?, ?> p = m.get("params") instanceof Map<?, ?> x ? x : Map.of();
        if (method.equals("notifications/cancelled") && listenId != null && listenId.equals(p.get("requestId"))) {
            stopListening();
            return;
        }
        if (method.equals("tools/call")) {
            String tool = p.get("name") instanceof String n ? n : "";
            String no = !only.isEmpty() && !only.contains(tool) ? "This agent may not use the tool " + name(tool) + ". It may use: " + String.join(", ", new java.util.TreeSet<>(only)) + "."
                : calls > 0 && made >= calls ? "This agent has used its " + calls + " calls. Answer with what is known, and say what is missing." : null;
            if (no != null) {
                log.warn("bridge: refused here: " + name(tool));
                if (id != null) write(error(id, CODE, no, "NOT_ALLOWED"));
                return;
            }
            made++;
        } else if (!only.isEmpty() && !java.util.List.of("initialize", "ping", "tools/list", "server/discover", "notifications/initialized", "notifications/cancelled").contains(method)) {
            if (id != null) write(error(id, -32601, "Method not found", null)); // resources, prompts, notices: not for this agent
            return;
        }
        try {
            HttpResponse<InputStream> r = pass(text, method, p);
            if (String.valueOf(r.headers().firstValue("Content-Type").orElse("")).startsWith("text/event-stream")) {
                listen(id, r.body());
                return;
            }
            answer(id, method, r);
        } catch (Account.Trouble e) {
            log.warn("bridge: " + name(method) + ": " + e.code);
            if (id != null) write(error(id, CODE, e.getMessage(), e.code));
        } catch (IOException | RuntimeException e) {
            log.error("bridge: " + name(method) + " failed: " + e.getClass().getSimpleName());
            if (id != null) write(error(id, CODE, "Cornerman's answer could not be read. The message may have been acted on; look before you repeat it.", "UNCERTAIN"));
        }
    }

    private HttpResponse<InputStream> pass(String text, String method, Map<?, ?> p) throws IOException {
        String token = account.accessToken(null);
        HttpResponse<InputStream> r = once(text, method, p, token);
        if (r.statusCode() != 401) return r;
        r.body().close();
        token = account.accessToken(token);
        r = once(text, method, p, token);
        if (r.statusCode() != 401) return r;
        r.body().close();
        throw Account.ended();
    }

    private HttpResponse<InputStream> once(String text, String method, Map<?, ?> p, String token) throws IOException {
        Map<String, Object> a = account.load();
        if (a == null) throw Account.notSignedIn();
        if (http == null || !site.equals(a.get("endpoint")) || !ca.equals(a.get("ca"))) {
            site = String.valueOf(a.get("endpoint"));
            ca = String.valueOf(a.get("ca"));
            http = Account.client(ca);
        }
        HttpRequest.Builder b = HttpRequest.newBuilder(URI.create(site + "/mcp")).header("Content-Type", "application/json")
            .header("Accept", "application/json, text/event-stream").header("Authorization", "Bearer " + token);
        Object v = p.get("_meta") instanceof Map<?, ?> meta ? meta.get(K + "protocolVersion") : null;
        if (v instanceof String version) {
            b.header("MCP-Protocol-Version", header(version)).header("Mcp-Method", header(method));
            if (p.get("name") instanceof String n) b.header("Mcp-Name", header(n));
        } else if (!negotiated.isEmpty() && !method.equals("initialize")) {
            b.header("MCP-Protocol-Version", negotiated);
        }
        return Account.send(http, b.POST(HttpRequest.BodyPublishers.ofString(text, StandardCharsets.UTF_8)), most);
    }

    /** A header value: as it is when plain, else in the form that MCP 2026-07-28 gives for it. */
    static String header(String s) {
        boolean plain = !s.isEmpty() && s.chars().allMatch(c -> c >= 0x21 && c <= 0x7e) && !s.startsWith("=?");
        return plain ? s : "=?base64?" + Base64.getEncoder().encodeToString(s.getBytes(StandardCharsets.UTF_8)) + "?=";
    }

    @SuppressWarnings("unchecked")
    private void answer(Object id, String method, HttpResponse<InputStream> r) throws IOException {
        byte[] body;
        try (InputStream in = r.body()) {
            body = in.readNBytes(MAX_ANSWER + 1);
        }
        int status = r.statusCode();
        if (id == null) {
            if (status >= 300) log.warn("bridge: " + name(method) + ": HTTP " + status);
            return;
        }
        if (body.length > MAX_ANSWER) throw new IOException("too long");
        Map<String, Object> m = null;
        try {
            if (Json.parse(new String(body, StandardCharsets.UTF_8)) instanceof Map<?, ?> x && "2.0".equals(x.get("jsonrpc"))) m = (Map<String, Object>) x;
        } catch (RuntimeException | StackOverflowError e) { /* not JSON */ }
        if (m == null) {
            if (status == 200) throw new IOException("not an MCP answer");
            log.warn("bridge: " + name(method) + ": HTTP " + status);
            write(error(id, CODE, status == 429 ? "Cornerman says: too many calls. Wait a minute." : "Cornerman does not take this call now (HTTP " + status + "). Try again later.", "NOT_AVAILABLE"));
            return;
        }
        if (method.equals("initialize") && m.get("result") instanceof Map<?, ?> res && res.get("protocolVersion") instanceof String v && v.matches("[0-9-]{10}")) negotiated = v;
        log.info("bridge: " + name(method) + ": HTTP " + status);
        if (m.get("id") == null && m.containsKey("error")) {
            m.put("id", id);
            write(Json.write(m));
            return;
        }
        if (!only.isEmpty() && method.equals("tools/list") && m.get("result") instanceof Map<?, ?> res && res.get("tools") instanceof java.util.List<?> l) {
            ((Map<String, Object>) res).put("tools", l.stream().filter(t -> t instanceof Map<?, ?> x && only.contains(String.valueOf(x.get("name")))).toList());
            write(Json.write(m));
            return;
        }
        // every byte stays as Cornerman wrote it; a line end can only stand between two parts of JSON, never in a text
        write(new String(body, StandardCharsets.UTF_8).strip().replace('\n', ' ').replace('\r', ' '));
    }

    // ---------- change notices (subscriptions/listen) ----------

    private void listen(Object id, InputStream events) {
        stopListening();
        listening = events;
        listenId = id;
        Thread t = new Thread(() -> {
            try (BufferedReader rd = new BufferedReader(new InputStreamReader(events, StandardCharsets.UTF_8))) {
                for (String l; (l = rd.readLine()) != null; ) if (l.startsWith("data:")) write(l.substring(5).strip());
            } catch (IOException e) {
                log.info("bridge: notices ended");
            }
        }, "notices");
        t.setDaemon(true);
        t.start();
    }

    private void stopListening() {
        InputStream s = listening;
        listening = null;
        listenId = null;
        if (s != null) try { s.close(); } catch (IOException ignored) { /* already gone */ }
    }

    /** A method name from the agent, fit for a log line. */
    private static String name(String s) {
        String t = s.replaceAll("[^A-Za-z0-9._/-]", "?");
        return t.length() > 60 ? t.substring(0, 60) : t;
    }

    private static String error(Object id, int code, String message, String word) {
        Map<String, Object> e = new LinkedHashMap<>();
        e.put("code", (long) code);
        e.put("message", message);
        if (word != null) e.put("data", new LinkedHashMap<>(Map.of("code", word)));
        Map<String, Object> m = new LinkedHashMap<>();
        m.put("jsonrpc", "2.0");
        m.put("id", id);
        m.put("error", e);
        return Json.write(m);
    }
}
