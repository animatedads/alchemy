/* Cornerman Teach client tests: sign-in and bridge. Architecture: Tom Dyer. Coding: Claude (Opus 5.6), 24 Dec 2026.
 * Sealed expectations BR01-BR12 (lane cornerman-teach, REQ-00014627). With no argument it runs against a stand-in
 * service that misbehaves on purpose; with "live WORK PORT RULES|NORULES" against a real Cornerman core that
 * tests/node/start_node.sh started. One line for each check; exit 1 on any FAIL. */
package org.rasenfalcon.cornerman.teach;

import java.io.ByteArrayInputStream;
import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.net.InetAddress;
import java.net.InetSocketAddress;
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.security.KeyStore;
import java.security.MessageDigest;
import java.time.Duration;
import java.util.ArrayList;
import java.util.Base64;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.concurrent.CopyOnWriteArrayList;
import java.util.concurrent.Executors;
import java.util.concurrent.atomic.AtomicReference;

import javax.net.ssl.KeyManagerFactory;
import javax.net.ssl.SSLContext;

import com.sun.net.httpserver.HttpExchange;
import com.sun.net.httpserver.HttpsConfigurator;
import com.sun.net.httpserver.HttpsServer;

public final class BridgeTests {
    static int pass, fail;
    static { // before the first HttpClient of this program, as in the product, where Account comes first
        if (Account.POLITE.isEmpty()) throw new IllegalStateException();
    }
    static final HttpClient PLAIN = HttpClient.newHttpClient();

    static void check(String id, boolean ok, String what) {
        System.out.println(id + (ok ? " PASS " : " FAIL ") + what);
        if (ok) pass++; else fail++;
    }

    @SuppressWarnings("unchecked")
    static Map<String, Object> m(Object o) { return o instanceof Map<?, ?> x ? (Map<String, Object>) x : Map.of(); }

    public static void main(String[] args) throws Exception {
        Path home = Files.createTempDirectory("bridge");
        if (args.length > 0 && args[0].equals("one")) { // a bridge as a program of its own
            Path h = Path.of(args[1]);
            new Bridge(new Account(h, LibraryCrypto.open(h), new TeachLog(h.resolve("teach.log"), null, "one")), new TeachLog(null, null, "one")).serve(System.in, System.out);
            return;
        }
        if (args.length > 0) live(home, Path.of(args[1]), args[2], args[3].equals("RULES")); else standIn(home);
        System.out.println(pass + " PASS, " + fail + " FAIL");
        System.exit(fail == 0 ? 0 : 1);
    }

    // ---------- the stand-in service ----------

    static final class Service {
        final HttpsServer server;
        final String site;
        final List<Map<String, Object>> seen = new CopyOnWriteArrayList<>();
        volatile String issuer, resource, tokenEndpoint, mode = "", access = "", refresh = "", challenge = "", redirect = "", client = "";
        volatile int renewals, n;
        volatile boolean revoked;
        volatile String revokeAt;                // null: a core before dev37
        final List<Map<String, String>> ended = new CopyOnWriteArrayList<>();

        Service(SSLContext ssl) throws IOException {
            server = HttpsServer.create(new InetSocketAddress(InetAddress.getByName("127.0.0.1"), 0), 16);
            server.setHttpsConfigurator(new HttpsConfigurator(ssl));
            server.setExecutor(Executors.newCachedThreadPool(r -> { Thread t = new Thread(r); t.setDaemon(true); return t; }));
            site = "https://localhost:" + server.getAddress().getPort();
            issuer = site;
            resource = site + "/mcp";
            tokenEndpoint = site + "/token";
            server.createContext("/", this::serve);
            server.start();
        }

        synchronized Map<String, Object> grant() {
            n++;
            access = "access-" + n + "-secret";
            refresh = "refresh-" + n + "-secret";
            return map("access_token", access, "refresh_token", refresh, "token_type", "Bearer", "expires_in", 3600L);
        }

        private void serve(HttpExchange x) throws IOException {
            String path = x.getRequestURI().getPath();
            String body = new String(x.getRequestBody().readAllBytes(), StandardCharsets.UTF_8);
            switch (path) {
                case "/.well-known/oauth-protected-resource/mcp" -> say(x, 200, Json.write(map("resource", resource, "authorization_servers", List.of(issuer))));
                case "/.well-known/oauth-authorization-server" -> say(x, 200, Json.write(map("issuer", issuer, "authorization_endpoint", site + "/authorize", "token_endpoint", tokenEndpoint,
                    "registration_endpoint", site + "/register", "code_challenge_methods_supported", List.of("S256"), revokeAt == null ? "x" : "revocation_endpoint", revokeAt == null ? "" : revokeAt)));
                case "/revoke" -> {
                    if (mode.equals("hang")) try { Thread.sleep(30000); } catch (InterruptedException e) { Thread.currentThread().interrupt(); }
                    ended.add(Account.query(body));
                    say(x, mode.equals("revoke503") ? 503 : 200, "");
                }
                case "/register" -> {
                    client = "dcr-1";
                    redirect = String.valueOf(((List<?>) m(Json.parse(body)).get("redirect_uris")).get(0));
                    say(x, 201, Json.write(map("client_id", client)));
                }
                case "/token" -> token(x, Account.query(body));
                case "/mcp" -> mcp(x, body);
                default -> say(x, 404, "{}");
            }
        }

        private synchronized void token(HttpExchange x, Map<String, String> f) throws IOException {
            if (mode.equals("token503")) { say(x, 503, "later"); return; }
            if ("authorization_code".equals(f.get("grant_type"))) {
                boolean ok = "code-1".equals(f.get("code")) && s256(f.get("code_verifier")).equals(challenge) && redirect.equals(f.get("redirect_uri")) && resource.equals(f.get("resource"));
                say(x, ok ? 200 : 400, Json.write(ok ? grant() : map("error", "invalid_grant")));
                return;
            }
            // the rule of the real core: a spent refresh token used again ends the sign-in
            if (revoked || !refresh.equals(f.get("refresh_token"))) {
                revoked = true;
                say(x, 400, Json.write(map("error", "invalid_grant")));
                return;
            }
            renewals++;
            try { Thread.sleep(150); } catch (InterruptedException e) { Thread.currentThread().interrupt(); }
            say(x, 200, Json.write(grant()));
        }

        private void mcp(HttpExchange x, String body) throws IOException {
            Map<String, Object> q = m(Json.parse(body));
            seen.add(map("body", body, "version", h(x, "MCP-Protocol-Version"), "method", h(x, "Mcp-Method"), "name", h(x, "Mcp-Name"), "auth", h(x, "Authorization")));
            if (revoked || !("Bearer " + access).equals(h(x, "Authorization"))) { say(x, 401, "{}"); return; }
            switch (mode) {
                case "cut" -> { x.close(); return; }
                case "half" -> { x.sendResponseHeaders(200, 500); x.getResponseBody().write("{\"jsonrpc\"".getBytes(StandardCharsets.UTF_8)); x.getResponseBody().flush(); x.close(); return; }
                case "503" -> { say(x, 503, "<h1>no</h1>"); return; }
                case "429" -> { say(x, 429, "slow down"); return; }
                case "302" -> { x.getResponseHeaders().set("Location", "https://elsewhere.example/mcp"); say(x, 302, ""); return; }
                case "html" -> { say(x, 200, "<h1>captive portal</h1>"); return; }
                case "nullid" -> { say(x, 400, "{\"jsonrpc\":\"2.0\",\"id\":null,\"error\":{\"code\":-32020,\"message\":\"x\"}}"); return; }
                case "pretty" -> { say(x, 200, "{\n \"jsonrpc\": \"2.0\",\r\n \"id\": 1, \"result\": {\"half\": 0.5, \"t\": \"a\\nb \u20ac\"}\n}\n"); return; }
                case "slow" -> { try { Thread.sleep(1500); } catch (InterruptedException e) { Thread.currentThread().interrupt(); } }
                case "tools" -> { if (body.contains("tools/list")) { say(x, 200, "{\"jsonrpc\":\"2.0\",\"id\":1,\"result\":{\"tools\":[{\"name\":\"rules.release\"},{\"name\":\"rules.call\",\"x\":0.5}]}}"); return; } }
                case "events" -> {
                    x.getResponseHeaders().set("Content-Type", "text/event-stream");
                    x.sendResponseHeaders(200, 0);
                    x.getResponseBody().write("event: message\ndata: {\"jsonrpc\":\"2.0\",\"method\":\"notifications/tools/list_changed\"}\n\n".getBytes(StandardCharsets.UTF_8));
                    x.getResponseBody().flush();
                    return; // stays open
                }
                default -> { }
            }
            if (!q.containsKey("id")) { x.sendResponseHeaders(202, -1); x.close(); return; }
            Object v = m(q.get("params")).get("protocolVersion");
            say(x, 200, Json.write(map("jsonrpc", "2.0", "id", q.get("id"), "result", v == null ? map("ok", true) : map("protocolVersion", v))));
        }

        private static String h(HttpExchange x, String n) { String s = x.getRequestHeaders().getFirst(n); return s == null ? "" : s; }

        private static void say(HttpExchange x, int status, String text) throws IOException {
            byte[] b = text.getBytes(StandardCharsets.UTF_8);
            x.getResponseHeaders().set("Content-Type", "application/json");
            x.sendResponseHeaders(status, b.length == 0 ? -1 : b.length);
            if (b.length > 0) x.getResponseBody().write(b);
            x.close();
        }
    }

    static Map<String, Object> map(Object... kv) {
        Map<String, Object> r = new LinkedHashMap<>();
        for (int i = 0; i < kv.length; i += 2) r.put((String) kv[i], kv[i + 1]);
        return r;
    }

    static String s256(String s) {
        try {
            return Base64.getUrlEncoder().withoutPadding().encodeToString(MessageDigest.getInstance("SHA-256").digest(String.valueOf(s).getBytes(StandardCharsets.US_ASCII)));
        } catch (java.security.GeneralSecurityException e) { throw new IllegalStateException(e); }
    }

    static int get(String url) {
        try {
            return PLAIN.send(HttpRequest.newBuilder(URI.create(url)).build(), HttpResponse.BodyHandlers.ofString()).statusCode();
        } catch (IOException | InterruptedException e) { return -1; }
    }

    static String trouble(Account a, String url, Path ca, java.util.function.Consumer<String> person) {
        try {
            a.signIn(url, ca, Duration.ofMillis(1500), person);
            return "";
        } catch (Account.Trouble e) { return e.code; } catch (IOException e) { return e.getClass().getSimpleName(); }
    }

    static List<String> bridge(Account a, TeachLog log, String... lines) throws IOException {
        ByteArrayOutputStream out = new ByteArrayOutputStream();
        new Bridge(a, log).serve(new ByteArrayInputStream((String.join("\n", lines) + "\n").getBytes(StandardCharsets.UTF_8)), out);
        return out.size() == 0 ? List.of() : List.of(out.toString(StandardCharsets.UTF_8).stripTrailing().split("\n"));
    }

    static String word(List<String> l) { return l.size() != 1 ? "lines " + l.size() : String.valueOf(m(m(m(Json.parse(l.get(0))).get("error")).get("data")).get("code")); }

    static void change(Path home, String k, Object v) throws IOException {
        LibraryCrypto c = LibraryCrypto.open(home);
        Map<String, Object> a = m(Json.parse(c.read(home.resolve("account.enc"), "_account")));
        a.put(k, v);
        c.write(home.resolve("account.enc"), "_account", Json.write(a));
    }

    static void standIn(Path home) throws Exception {
        Path ks = home.resolve("t.p12");
        Process p = new ProcessBuilder(Path.of(System.getProperty("java.home"), "bin", "keytool").toString(), "-genkeypair", "-alias", "t", "-keyalg", "EC", "-storetype", "PKCS12", "-keystore", ks.toString(),
            "-storepass", "testing", "-dname", "CN=localhost", "-ext", "san=dns:localhost", "-validity", "2").redirectErrorStream(true).start();
        p.getInputStream().readAllBytes();
        if (p.waitFor() != 0) { System.out.println("FAIL environment: keytool"); System.exit(1); }
        KeyStore k = KeyStore.getInstance(ks.toFile(), "testing".toCharArray());
        KeyManagerFactory kmf = KeyManagerFactory.getInstance(KeyManagerFactory.getDefaultAlgorithm());
        kmf.init(k, "testing".toCharArray());
        SSLContext ssl = SSLContext.getInstance("TLS");
        ssl.init(kmf.getKeyManagers(), null, null);
        Path ca = home.resolve("ca.crt");
        Files.writeString(ca, "-----BEGIN CERTIFICATE-----\n" + Base64.getMimeEncoder(64, "\n".getBytes()).encodeToString(k.getCertificate("t").getEncoded()) + "\n-----END CERTIFICATE-----\n");
        Service s = new Service(ssl);
        TeachLog log = new TeachLog(home.resolve("teach.log"), null, "test");
        Account a = new Account(home, LibraryCrypto.open(home), log);
        Path stored = home.resolve("account.enc");

        check("BR06", word(bridge(a, log, "{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"ping\"}")).equals("NOT_SIGNED_IN"), "not signed in is said, with the command that helps");

        // BR02
        boolean addresses = true;
        for (String bad : List.of("http://localhost/", "https://u:p@localhost/", "https://localhost/x", "https://localhost/?a", "ftp://x", "nonsense", "https://localhost/#a", "")) addresses &= trouble(a, bad, ca, x -> { }).equals("BAD_ADDRESS");
        check("BR02", addresses && Account.site("HTTPS://LocalHost:443/").equals("https://localhost"), "only https://host[:port]");
        s.issuer = "https://evil.example";
        String i1 = trouble(a, s.site, ca, x -> { });
        s.issuer = s.site;
        s.resource = "https://evil.example/mcp";
        String i2 = trouble(a, s.site, ca, x -> { });
        s.resource = s.site + "/mcp";
        s.tokenEndpoint = "https://localhost.evil.example/token";
        String i3 = trouble(a, s.site, ca, x -> { });
        s.tokenEndpoint = s.site + ".evil.example/token";
        String i4 = trouble(a, s.site, ca, x -> { });
        s.tokenEndpoint = s.site + "/token";
        check("BR02", List.of(i1, i2, i3, i4).stream().allMatch("NOT_CORNERMAN"::equals), "metadata that names another issuer, resource or token address is refused " + List.of(i1, i2, i3, i4));
        check("BR11", trouble(a, s.site, null, x -> { }).equals("NOT_REACHED") && !Files.exists(stored), "a certificate that nobody vouches for is refused, and nothing is stored");

        // BR01: wrong answers do not end the wait and store nothing
        List<Integer> codes = new ArrayList<>();
        AtomicReference<String> address = new AtomicReference<>("");
        String none = trouble(a, s.site, ca, x -> {
            address.set(x);
            Map<String, String> q = Account.query(URI.create(x).getRawQuery());
            String r = q.get("redirect_uri"), st = q.get("state"), iss = java.net.URLEncoder.encode(s.site, StandardCharsets.UTF_8);
            codes.add(get(r + "?code=code-1&state=wrong&iss=" + iss));
            codes.add(get(r + "?code=code-1&state=" + st + "&iss=https%3A%2F%2Fevil.example"));
            codes.add(get(r + "?code=code-1&state=" + st));
            codes.add(get(r + "?code=code-1&state=" + st + "&state=" + st + "&iss=" + iss));
            codes.add(get(r + "?state=" + st + "&iss=" + iss));
            codes.add(get(r.replace("/callback", "/other") + "?code=code-1&state=" + st + "&iss=" + iss));
        });
        check("BR01", none.equals("TIMED_OUT") && codes.equals(List.of(400, 400, 400, 400, 400, 400)) && !Files.exists(stored), "wrong state, wrong or no iss, a doubled name, no code, another path: refused, nothing stored " + codes + " " + none);
        check("BR01", address.get().contains("redirect_uri=http%3A%2F%2F127.0.0.1%3A") && address.get().contains("code_challenge_method=S256"), "the answer comes to 127.0.0.1, with PKCE S256");
        String no = trouble(a, s.site, ca, x -> person(s, x, "error=access_denied"));
        check("BR01", no.equals("DENIED") && !Files.exists(stored), "a no on the page is a no");
        String yes = trouble(a, s.site, ca, x -> person(s, x, "code=code-1"));
        check("BR01", yes.isEmpty() && a.describe().get("status").equals("SIGNED_IN"), "a yes signs in " + yes);

        // BR04
        String modern = "\"_meta\":{\"io.modelcontextprotocol/protocolVersion\":\"2026-07-28\",\"io.modelcontextprotocol/clientCapabilities\":{}}";
        s.seen.clear();
        List<String> l = bridge(a, log, "{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"initialize\",\"params\":{\"protocolVersion\":\"2025-11-25\"}}", "{\"jsonrpc\":\"2.0\",\"method\":\"notifications/initialized\"}",
            "{\"jsonrpc\":\"2.0\",\"id\":2,\"method\":\"tools/list\"}", "{\"jsonrpc\":\"2.0\",\"id\":3,\"method\":\"tools/call\",\"params\":{\"name\":\"a.b\"," + modern + "}}",
            "{\"jsonrpc\":\"2.0\",\"id\":4,\"method\":\"tools/call\",\"params\":{\"name\":\"\u00e9\\r\\nX-Evil: 1\"," + modern + "}}");
        check("BR04", l.size() == 4 && s.seen.size() == 5 && s.seen.get(0).get("version").equals("") && s.seen.get(2).get("version").equals("2025-11-25") && s.seen.get(3).get("version").equals("2026-07-28")
            && s.seen.get(3).get("method").equals("tools/call") && s.seen.get(3).get("name").equals("a.b") && String.valueOf(s.seen.get(4).get("name")).startsWith("=?base64?") && s.seen.get(4).get("body").toString().contains("\u00e9"),
            "three revisions, their headers, a notification without an answer, and a name that cannot break a header");
        s.mode = "pretty";
        l = bridge(a, log, "{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"tools/list\"}");
        check("BR04", l.size() == 1 && l.get(0).contains("0.5") && "a\nb \u20ac".equals(m(m(Json.parse(l.get(0))).get("result")).get("t")), "an answer of many lines becomes one line and keeps its values");
        s.mode = "nullid";
        l = bridge(a, log, "{\"jsonrpc\":\"2.0\",\"id\":\"q\",\"method\":\"tools/list\"}");
        check("BR04", l.size() == 1 && "q".equals(m(Json.parse(l.get(0))).get("id")), "an error without an id gets the id of its question, so that no agent waits for ever");
        s.mode = "events";
        java.io.PipedOutputStream feed = new java.io.PipedOutputStream();
        java.io.PipedInputStream in = new java.io.PipedInputStream(feed);
        ByteArrayOutputStream out = new ByteArrayOutputStream();
        Thread t = new Thread(() -> { try { new Bridge(a, log).serve(in, out); } catch (IOException e) { throw new IllegalStateException(e); } });
        t.start();
        feed.write("{\"jsonrpc\":\"2.0\",\"id\":7,\"method\":\"subscriptions/listen\"}\n".getBytes());
        feed.flush();
        for (int i = 0; i < 50 && !out.toString().contains("list_changed"); i++) Thread.sleep(100);
        s.mode = "";
        feed.write("{\"jsonrpc\":\"2.0\",\"id\":8,\"method\":\"ping\"}\n".getBytes());
        feed.flush();
        for (int i = 0; i < 50 && !out.toString().contains("\"id\":8"); i++) Thread.sleep(100);
        feed.close();
        t.join(5000);
        check("BR04", out.toString().contains("list_changed") && out.toString().contains("\"id\":8") && !t.isAlive(), "notices of a changed tool list arrive while other calls go on, and the end of input ends the bridge");

        // AU01-AU03 (REQ-00014829)
        s.seen.clear();
        s.mode = "tools";
        ByteArrayOutputStream few = new ByteArrayOutputStream();
        new Bridge(a, log, java.util.Set.of("rules.call", "rules.describe"), 2).serve(new ByteArrayInputStream(String.join("\n", "{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"tools/list\"}",
            "{\"jsonrpc\":\"2.0\",\"id\":2,\"method\":\"tools/call\",\"params\":{\"name\":\"rules.release\"}}", "{\"jsonrpc\":\"2.0\",\"id\":3,\"method\":\"tools/call\",\"params\":{\"name\":\"rules.call\"}}",
            "{\"jsonrpc\":\"2.0\",\"id\":4,\"method\":\"resources/list\"}", "{\"jsonrpc\":\"2.0\",\"id\":5,\"method\":\"tools/call\",\"params\":{\"name\":\"rules.describe\"}}",
            "{\"jsonrpc\":\"2.0\",\"id\":6,\"method\":\"tools/call\",\"params\":{\"name\":\"rules.call\"}}", "{\"jsonrpc\":\"2.0\",\"id\":7,\"method\":\"tools/call\"}",
            "{\"jsonrpc\":\"2.0\",\"method\":\"tools/call\",\"params\":{\"name\":\"rules.release\"}}", "").getBytes(StandardCharsets.UTF_8)), few);
        s.mode = "";
        List<String> f = List.of(few.toString(StandardCharsets.UTF_8).strip().split("\n"));
        long went = s.seen.stream().filter(x -> String.valueOf(x.get("body")).contains("tools/call")).count();
        check("AU01", f.size() == 7 && f.get(0).contains("rules.call") && f.get(0).contains("0.5") && !f.get(0).contains("rules.release") && f.get(1).contains("NOT_ALLOWED") && f.get(3).contains("-32601") && f.get(6).contains("NOT_ALLOWED"),
            "only the named tools are listed and passed on; another, one with no name, and other methods are refused here " + f);
        check("AU01", went == 2 && s.seen.stream().noneMatch(x -> String.valueOf(x.get("body")).contains("rules.release")), "what is refused is never sent, also not as a notification");
        check("AU02", f.get(2).contains("ok") && f.get(4).contains("ok") && f.get(5).contains("used its 2 calls"), "after its number of calls it is told so");
        java.time.Duration usual = Bridge.most;
        Bridge.most = Duration.ofMillis(300);
        s.mode = "slow";
        String slow = word(bridge(a, log, "{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"tools/call\",\"params\":{\"name\":\"x\"}}"));
        Bridge.most = usual;
        s.mode = "";
        check("AU03", slow.equals("UNCERTAIN") && usual.toMinutes() == 15, "it waits 15 minutes; after that the answer is uncertain, and it is not sent again");

        // BR05
        change(home, "until", 0L);
        s.renewals = 0;
        l = bridge(a, log, "{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"ping\"}");
        check("BR05", l.size() == 1 && l.get(0).contains("ok") && s.renewals == 1, "a token that has run out is renewed before the call");
        synchronized (s) { s.access = "changed"; }
        s.seen.clear();
        l = bridge(a, log, "{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"ping\"}");
        check("BR05", l.get(0).contains("ok") && s.renewals == 2 && s.seen.size() == 2, "a token that Cornerman refuses is renewed once and the message goes again");
        boolean held = true;
        for (int round = 0; round < 5; round++) {
            change(home, "until", 0L);
            int before = s.renewals;
            List<Thread> many = new ArrayList<>();
            List<String> got = new CopyOnWriteArrayList<>();
            for (int i = 0; i < 6; i++) {
                Account own = new Account(home, LibraryCrypto.open(home), log);
                Thread b = new Thread(() -> { try { got.addAll(bridge(own, log, "{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"ping\"}")); } catch (Exception e) { got.add(e.toString()); } });
                many.add(b);
                b.start();
            }
            for (Thread b : many) b.join();
            held &= got.size() == 6 && got.stream().allMatch(g -> g.contains("\"ok\"")) && s.renewals == before + 1 && !s.revoked;
            if (!held) { System.out.println("  " + got + " renewals " + (s.renewals - before)); break; }
        }
        check("BR05", held, "six bridges with one token that has run out: one renewal, six answers, five times");
        change(home, "until", 0L);
        int programs = s.renewals;
        List<Process> own = new ArrayList<>();
        for (int i = 0; i < 6; i++) {
            Process o = new ProcessBuilder(Path.of(System.getProperty("java.home"), "bin", "java").toString(), "-cp", System.getProperty("java.class.path"), "org.rasenfalcon.cornerman.teach.BridgeTests", "one", home.toString())
                .redirectError(ProcessBuilder.Redirect.DISCARD).start();
            own.add(o);
        }
        for (Process o : own) try (java.io.OutputStream w = o.getOutputStream()) { w.write("{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"ping\"}\n".getBytes()); }
        int fine = 0;
        for (Process o : own) if (new String(o.getInputStream().readAllBytes(), StandardCharsets.UTF_8).contains("\"ok\"")) fine++;
        check("BR05", fine == 6 && s.renewals == programs + 1, "the same with six programs: " + fine + " answers, " + (s.renewals - programs) + " renewal");
        s.mode = "token503";
        change(home, "until", 0L);
        String later = word(bridge(a, log, "{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"ping\"}"));
        s.mode = "";
        l = bridge(a, log, "{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"ping\"}");
        check("BR05", later.equals("NOT_AVAILABLE") && l.get(0).contains("ok"), "a service that cannot renew now does not end the sign-in");

        // BR06, BR07
        Map<String, String> want = new LinkedHashMap<>(Map.of("cut", "UNCERTAIN", "half", "UNCERTAIN", "503", "NOT_AVAILABLE", "429", "NOT_AVAILABLE", "302", "NOT_AVAILABLE", "html", "UNCERTAIN"));
        StringBuilder wrong = new StringBuilder();
        for (Map.Entry<String, String> e : want.entrySet()) {
            s.mode = e.getKey();
            s.seen.clear();
            String w = word(bridge(a, log, "{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"tools/call\",\"params\":{\"name\":\"x\"}}"));
            if (!w.equals(e.getValue()) || s.seen.size() != 1) wrong.append(' ').append(e.getKey()).append('=').append(w).append(" sent ").append(s.seen.size());
        }
        s.mode = "";
        check("BR07", wrong.isEmpty(), "a cut line, half an answer, 503, 429, a redirect, a web page: one error, sent once" + wrong);
        l = bridge(a, log, "x".repeat(Bridge.MAX_LINE + 5), "not json", "[1]", "{\"jsonrpc\":\"2.0\",\"id\":5,\"method\":\"ping\"}");
        check("BR08", l.size() == 4 && l.get(0).contains("over 1 MiB") && l.get(1).contains("-32700") && l.get(2).contains("-32600") && l.get(3).contains("\"id\":5"), "too long, no JSON, a list: an error each, and the next call works");
        s.revoked = true;
        String e1 = word(bridge(a, log, "{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"ping\"}")), e2 = word(bridge(a, log, "{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"ping\"}"));
        check("BR06", e1.equals("SIGNIN_ENDED") && e2.equals("SIGNIN_ENDED"), "a sign-in that Cornerman has ended is said, each time");
        s.revoked = false;
        trouble(a, s.site, ca, x -> person(s, x, "code=code-1"));

        // SO01-SO07 (REQ-00015111): signing out ends the access at Cornerman too
        s.mode = "";
        Account.Out o = a.signOut();
        check("SO03", o.held() && o.code().equals("TOO_OLD") && !Files.exists(stored) && s.ended.isEmpty(), "a core that cannot do it: signed out here, and that is said " + o);
        s.revokeAt = s.site + "/revoke";
        trouble(a, s.site, ca, x -> person(s, x, "code=code-1"));
        String mine0 = s.refresh;
        o = a.signOut();
        check("SO01", o.code().isEmpty() && !Files.exists(stored) && s.ended.size() == 1 && mine0.equals(s.ended.get(0).get("token")) && s.client.equals(s.ended.get(0).get("client_id")), "ended there with its own token, then deleted here " + o);
        o = a.signOut();
        check("SO01", !o.held() && s.ended.size() == 1, "nothing to sign out of: nothing is asked");
        for (String how : List.of("https://elsewhere.example/revoke", s.site + ".evil.example/revoke", "http" + s.site.substring(5) + "/revoke")) {
            s.revokeAt = how;
            trouble(a, s.site, ca, x -> person(s, x, "code=code-1"));
            o = a.signOut();
            check("SO05", o.code().equals("NOT_CORNERMAN") && !Files.exists(stored) && s.ended.size() == 1, "the token does not go to " + how.replace(s.site, "SITE"));
        }
        s.revokeAt = s.site + "/revoke";
        trouble(a, s.site, ca, x -> person(s, x, "code=code-1"));
        s.mode = "revoke503";
        o = a.signOut();
        check("SO03", o.code().equals("REFUSED") && !Files.exists(stored), "refused there: signed out here, and that is said");
        s.mode = "";
        trouble(a, s.site, ca, x -> person(s, x, "code=code-1"));
        s.mode = "hang";
        long t0 = System.nanoTime();
        o = a.signOut();
        long ms = (System.nanoTime() - t0) / 1_000_000;
        check("SO06", !o.code().isEmpty() && !Files.exists(stored) && ms < 15000, "nothing answers: signed out here after " + ms + " ms, " + o.code());
        s.mode = "";
        trouble(a, s.site, ca, x -> person(s, x, "code=code-1"));
        String first = s.refresh;
        int had = s.ended.size();
        String refusedNow = trouble(a, s.site, ca, x -> person(s, x, "error=access_denied"));
        check("SO07", refusedNow.equals("DENIED") && s.ended.size() == had && Files.exists(stored), "a sign-in that is not finished ends nothing");
        String again = trouble(a, s.site, ca, x -> person(s, x, "code=code-1"));
        check("SO07", again.isEmpty() && s.ended.size() == had + 1 && first.equals(s.ended.get(had).get("token")) && !first.equals(s.refresh), "signing in again ends the earlier access, and that one only");
        Files.write(stored, new byte[] {1, 2, 3});
        o = a.signOut();
        check("SO03", o.held() && o.code().equals("UNREADABLE") && !Files.exists(stored), "a sign-in that cannot be read is deleted all the same");
        trouble(a, s.site, ca, x -> person(s, x, "code=code-1"));
        s.server.stop(0);
        check("BR06", word(bridge(a, log, "{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"ping\"}")).equals("NOT_REACHED"), "a service that is not there is said, and that nothing was sent");

        // BR03
        String logged = Files.readString(home.resolve("teach.log")), file = Files.readString(stored, StandardCharsets.ISO_8859_1);
        boolean secret = false;
        for (String w : List.of("-secret", "code-1", "Bearer")) secret |= logged.contains(w) || file.contains(w) || Json.write(a.describe()).contains(w);
        boolean mine = !stored.getFileSystem().supportedFileAttributeViews().contains("posix") || Files.getPosixFilePermissions(stored).size() == 2;
        check("BR03", !secret && mine, "no token in the log, in the file as it lies there, or in what may be shown; the file is the owner's");
        Account.Out out1 = a.signOut(), out2 = a.signOut();
        check("BR09", out1.held() && !out1.code().isEmpty() && !out2.held() && !Files.exists(stored) && a.describe().get("status").equals("NOT_SIGNED_IN"), "signing out leaves no token here");
    }

    /** The person on the stand-in's page: it only knows the challenge and sends the answer. */
    static void person(Service s, String address, String answer) {
        Map<String, String> q = Account.query(URI.create(address).getRawQuery());
        s.challenge = q.get("code_challenge");
        get(q.get("redirect_uri") + "?" + answer + "&state=" + q.get("state") + "&iss=" + java.net.URLEncoder.encode(s.site, StandardCharsets.UTF_8));
    }

    // ---------- the real core ----------

    static void live(Path home, Path work, String port, boolean rules) throws Exception {
        String site = "https://localhost:" + port;
        TeachLog log = new TeachLog(home.resolve("teach.log"), null, "live");
        Account a = new Account(home, LibraryCrypto.open(home), log);
        Path ca = work.resolve("tls.crt");
        String session = Files.readString(work.resolve("session")).strip();
        HttpClient tls = Account.client(Files.readString(ca));
        java.util.function.Function<String, java.util.function.Consumer<String>> says = word -> x -> {
            try {
                String page = tls.send(HttpRequest.newBuilder(URI.create(x)).header("Cookie", "cm_session=" + session).build(), HttpResponse.BodyHandlers.ofString()).body();
                String tx = page.replaceAll("(?s).*name=\"tx\" value=\"([^\"]*)\".*", "$1");
                String origin = site;      // a core before dev37 takes forms only from its public name
                if (tls.send(HttpRequest.newBuilder(URI.create(site + "/authorize")).header("Origin", site).header("Content-Type", "application/x-www-form-urlencoded").POST(HttpRequest.BodyPublishers.ofString("tx=none")).build(), HttpResponse.BodyHandlers.ofString()).statusCode() == 403) origin = "https://cornerman.rasenfalcon.com";
                HttpResponse<String> r = tls.send(HttpRequest.newBuilder(URI.create(site + "/authorize")).header("Cookie", "cm_session=" + session).header("Origin", origin)
                    .header("Content-Type", "application/x-www-form-urlencoded").POST(HttpRequest.BodyPublishers.ofString("tx=" + tx + "&decision=" + word)).build(), HttpResponse.BodyHandlers.ofString());
                get(r.headers().firstValue("Location").orElse("http://127.0.0.1:1/"));
            } catch (IOException | InterruptedException e) { throw new IllegalStateException(e); }
        };
        a_live(a, site, ca, log, home, says, rules);
    }

    private static void a_live(Account a, String site, Path ca, TeachLog log, Path home, java.util.function.Function<String, java.util.function.Consumer<String>> says, boolean rules) throws Exception {
        check("BR10", code(a, site, ca, says.apply("deny")).equals("DENIED"), "a no on the real consent page");
        check("BR10", code(a, site, ca, says.apply("allow")).isEmpty(), "a yes on the real consent page signs in");
        String modern = "\"_meta\":{\"io.modelcontextprotocol/protocolVersion\":\"2026-07-28\",\"io.modelcontextprotocol/clientCapabilities\":{},\"io.modelcontextprotocol/clientInfo\":{\"name\":\"t\",\"version\":\"1\"}}";
        for (String v : List.of("2025-06-18", "2025-11-25")) {
            List<String> l = bridge(a, log, "{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"initialize\",\"params\":{\"protocolVersion\":\"" + v + "\",\"capabilities\":{},\"clientInfo\":{\"name\":\"t\",\"version\":\"1\"}}}",
                "{\"jsonrpc\":\"2.0\",\"method\":\"notifications/initialized\"}", "{\"jsonrpc\":\"2.0\",\"id\":2,\"method\":\"tools/list\"}");
            check("BR10", l.size() == 2 && v.equals(m(m(Json.parse(l.get(0))).get("result")).get("protocolVersion")) && m(m(Json.parse(l.get(1))).get("result")).get("tools") instanceof List<?> t && !t.isEmpty(), "the real core in revision " + v + " " + l.stream().map(z -> z.substring(0, Math.min(150, z.length()))).filter(z -> !z.contains("\"result\"")).toList());
        }
        List<String> l = bridge(a, log, "{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"server/discover\",\"params\":{" + modern + "}}", "{\"jsonrpc\":\"2.0\",\"id\":2,\"method\":\"tools/call\",\"params\":{\"name\":\"cornerman.plugins\",\"arguments\":{}," + modern + "}}",
            "{\"jsonrpc\":\"2.0\",\"id\":3,\"method\":\"tools/call\",\"params\":{\"name\":\"rules.endpoints\",\"arguments\":{}," + modern + "}}");
        boolean third = l.size() == 3 && m(Json.parse(l.get(2))).containsKey("result") && !Boolean.TRUE.equals(m(m(Json.parse(l.get(2))).get("result")).get("isError"));
        check("BR10", l.size() == 3 && l.get(0).contains("supportedVersions") && l.get(1).contains("resultType") && third == rules, "the real core in revision 2026-07-28, and the rules plugin " + (rules ? "answers" : "is said not to be there"));
        change(home, "until", 0L);
        l = bridge(a, log, "{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"tools/list\",\"params\":{" + modern + "}}");
        check("BR10", l.size() == 1 && l.get(0).contains("\"tools\""), "the real core renews the sign-in");
        Map<String, Object> old = m(Json.parse(LibraryCrypto.open(home).read(home.resolve("account.enc"), "_account")));
        change(home, "until", 0L);
        bridge(a, log, "{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"ping\"}");
        change(home, "refresh", old.get("refresh"));
        change(home, "until", 0L);
        check("BR10", word(bridge(a, log, "{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"tools/list\"}")).equals("SIGNIN_ENDED"), "the real core ends a sign-in whose spent renewal is used again, and it is said");

        // SO02, SO07, SO08 (REQ-00015111) on the real core
        Path enc = home.resolve("account.enc");
        String ask = "{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"tools/list\",\"params\":{" + modern + "}}";
        a.signOut();
        code(a, site, ca, says.apply("allow"));
        byte[] copy = Files.readAllBytes(enc);
        Account.Out o = a.signOut();
        boolean can = !o.code().equals("TOO_OLD");
        if (!can) { check("SO03", !Files.exists(enc), "this core is older than dev37: signed out here, and that is said"); return; }
        Files.write(enc, copy);
        List<String> raw = bridge(a, log, ask);
        String byAccess = word(raw) + (raw.get(0).contains("\"tools\"") ? " IT STILL WORKS" : "");
        Files.write(enc, copy);
        change(home, "until", 0L);
        String byRefresh = word(bridge(a, log, ask));
        check("SO02", o.code().isEmpty() && byAccess.equals("SIGNIN_ENDED") && byRefresh.equals("SIGNIN_ENDED"), "a copy of the old sign-in is refused: " + byAccess + ", " + byRefresh);
        Files.deleteIfExists(enc);
        code(a, site, ca, says.apply("allow"));
        copy = Files.readAllBytes(enc);
        code(a, site, ca, says.apply("allow"));
        byte[] now = Files.readAllBytes(enc);
        boolean works = bridge(a, log, ask).get(0).contains("\"tools\"");
        Files.write(enc, copy);
        String older = word(bridge(a, log, ask));
        Files.write(enc, now);
        check("SO07", works && older.equals("SIGNIN_ENDED"), "signing in again: the new one works, the earlier one is refused");
        // the waiting room: one bridge, quiet for longer than a new connection may be, then for less
        java.io.PipedOutputStream give = new java.io.PipedOutputStream();
        java.io.PipedInputStream take = new java.io.PipedInputStream(give, 1 << 16);
        ByteArrayOutputStream got = new ByteArrayOutputStream();
        Thread b = new Thread(() -> { try { new Bridge(a, log).serve(take, got); } catch (IOException e) { /* the end */ } });
        b.start();
        int i = 0;
        for (int quiet : new int[] {0, 2, 17, 62}) {
            Thread.sleep(quiet * 1000L);
            give.write(("{\"jsonrpc\":\"2.0\",\"id\":" + ++i + ",\"method\":\"tools/list\",\"params\":{" + modern + "}}\n").getBytes(StandardCharsets.UTF_8));
            give.flush();
            Thread.sleep(1500);
        }
        give.close();
        b.join(10000);
        List<String> all = List.of(got.toString(StandardCharsets.UTF_8).strip().split("\n"));
        check("SO08", all.size() == 4 && all.stream().allMatch(x -> x.contains("\"tools\"")), "one bridge, quiet for 2, 17 and 62 seconds: each question answered once, " + all.size() + " answers");
    }

    private static String code(Account a, String site, Path ca, java.util.function.Consumer<String> person) {
        try {
            a.signIn(site, ca, Duration.ofSeconds(30), person);
            return "";
        } catch (Account.Trouble e) { return e.code; } catch (IOException e) { return e.toString(); }
    }
}
