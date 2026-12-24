/* Cornerman Teach client. Architecture: Tom Dyer. Coding: Claude (Opus 5.6), 24 Dec 2026. */
package org.rasenfalcon.cornerman.teach;

import java.io.ByteArrayInputStream;
import java.io.IOException;
import java.io.InputStream;
import java.net.ConnectException;
import java.net.InetAddress;
import java.net.InetSocketAddress;
import java.net.URI;
import java.net.URLDecoder;
import java.net.URLEncoder;
import java.net.http.HttpClient;
import java.net.http.HttpConnectTimeoutException;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.channels.FileChannel;
import java.nio.channels.FileLock;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.StandardOpenOption;
import java.security.GeneralSecurityException;
import java.security.KeyStore;
import java.security.MessageDigest;
import java.security.SecureRandom;
import java.security.cert.Certificate;
import java.security.cert.CertificateFactory;
import java.security.cert.X509Certificate;
import java.time.Duration;
import java.time.Instant;
import java.util.Arrays;
import java.util.Base64;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.concurrent.CompletableFuture;
import java.util.concurrent.TimeUnit;
import java.util.concurrent.TimeoutException;
import java.util.function.Consumer;

import javax.net.ssl.SSLContext;
import javax.net.ssl.TrustManager;
import javax.net.ssl.TrustManagerFactory;
import javax.net.ssl.X509TrustManager;

/**
 * dev16 (sealed BR01-BR12, REQ-00014627): the person's sign-in to Cornerman, for the bridge.
 * Cornerman's own OAuth: published metadata, registration of a public client, PKCE S256, the answer on
 * 127.0.0.1. The person signs in and says Allow in their own browser; this program never sees how.
 * Tokens are kept in account.enc under the library's key, readable by the owner. A renewal spends the old
 * refresh token, and a spent one used again ends the sign-in at Cornerman, so renewals hold a file lock.
 */
@SuppressWarnings("try") // the lock is held, not used
final class Account {
    /** What went wrong, as a word a program can use and a sentence for a person. No message holds a token. */
    static final class Trouble extends IOException {
        private static final long serialVersionUID = 1L;
        final String code;

        Trouble(String code, String says) { super(says); this.code = code; }
    }

    static final Trouble notSignedIn() {
        return new Trouble("NOT_SIGNED_IN", "This computer is not signed in to Cornerman. Run: cornerman-teach signin https://your-cornerman");
    }

    static final Trouble ended() {
        return new Trouble("SIGNIN_ENDED", "The sign-in to Cornerman has ended. Sign in again: cornerman-teach signin");
    }

    private static final String NAME = "_account";
    private static final int MAX_ANSWER = 1 << 16;
    /** Seconds that an idle connection is kept. */
    static final String POLITE;
    static {
        // a Cornerman node gives each open connection one of its few workers, also an idle one: do not sit on it
        if (System.getProperty("jdk.httpclient.keepalive.timeout") == null) System.setProperty("jdk.httpclient.keepalive.timeout", "1");
        POLITE = System.getProperty("jdk.httpclient.keepalive.timeout");
    }

    /** A file lock is held by a whole program, so the threads of one program wait here first. */
    private static final java.util.concurrent.locks.ReentrantLock HERE = new java.util.concurrent.locks.ReentrantLock();
    private final Path file;
    private final Path lockFile;
    private final LibraryCrypto crypto;
    private final TeachLog log;

    Account(Path base, LibraryCrypto crypto, TeachLog log) {
        this.file = base.resolve("account.enc");
        this.lockFile = base.resolve("account.lock");
        this.crypto = crypto;
        this.log = log;
    }

    // ---------- the stored sign-in ----------

    @SuppressWarnings("unchecked")
    Map<String, Object> load() throws IOException {
        if (!Files.exists(file)) return null;
        try {
            return (Map<String, Object>) Json.parse(crypto.read(file, NAME));
        } catch (RuntimeException e) {
            throw new IOException("the stored sign-in cannot be read");
        }
    }

    private void store(Map<String, Object> a) throws IOException { crypto.write(file, NAME, Json.write(a)); }

    /** What may be shown: never a token. */
    Map<String, Object> describe() throws IOException {
        Map<String, Object> a = load();
        Map<String, Object> d = new LinkedHashMap<>();
        d.put("status", a == null ? "NOT_SIGNED_IN" : "SIGNED_IN");
        if (a != null) {
            d.put("endpoint", a.get("endpoint"));
            d.put("since", a.get("since"));
        }
        return d;
    }

    /** What became of a sign-in: held here is false when there was none; code is "" when Cornerman ended the access. */
    record Out(boolean held, String site, String code) { }

    /** Ends the access at Cornerman, then deletes the sign-in here, whatever Cornerman said (SO01-SO06, dev19). */
    Out signOut() throws IOException {
        try (Held h = hold()) {
            boolean was = Files.exists(file);
            String site = "", code = "";
            try {
                Map<String, Object> a = load();
                if (a != null) {
                    site = String.valueOf(a.get("endpoint"));
                    code = revoke(a);
                }
            } catch (IOException e) {
                code = "UNREADABLE";
            } finally {
                Files.deleteIfExists(file);
            }
            if (was) log.info("account: signed out on this computer; at Cornerman: " + (code.isEmpty() ? "ended" : "not ended, " + code));
            return new Out(was, site, code);
        }
    }

    /** Asks Cornerman to end what a sign-in gave (RFC 7009). Answers "" or a code; never throws, and never says a token. */
    private static String revoke(Map<String, Object> a) {
        if (Boolean.TRUE.equals(a.get("ended"))) return "";
        try {
            String site = site(String.valueOf(a.get("endpoint")));
            HttpClient http = client(String.valueOf(a.get("ca")));
            HttpResponse<InputStream> m = send(http, HttpRequest.newBuilder(URI.create(site + "/.well-known/oauth-authorization-server")).header("Accept", "application/json").GET(), QUICK);
            Map<String, Object> meta = json(m);
            if (m.statusCode() != 200 || !site.equals(meta.get("issuer"))) return "NOT_CORNERMAN";
            if (!(meta.get("revocation_endpoint") instanceof String to)) return "TOO_OLD";      // a core before dev37
            if (!to.startsWith(site + "/")) return "NOT_CORNERMAN";
            Map<String, String> f = new LinkedHashMap<>();
            f.put("token", String.valueOf(a.get("refresh")));
            f.put("token_type_hint", "refresh_token");
            f.put("client_id", String.valueOf(a.get("clientId")));
            HttpResponse<InputStream> r = send(http, HttpRequest.newBuilder(URI.create(to)).header("Content-Type", "application/x-www-form-urlencoded").POST(HttpRequest.BodyPublishers.ofString(form(f))), QUICK);
            r.body().close();
            return r.statusCode() == 200 ? "" : "REFUSED";
        } catch (Trouble e) {
            return e.code;
        } catch (IOException | RuntimeException e) {
            return "NOT_REACHED";
        }
    }
    /** For one of the two questions of a sign-out: nobody waits minutes to leave. */
    private static final Duration QUICK = Duration.ofSeconds(6);

    /** One renewal at a time on this computer, in this program and in every other. */
    private Held hold() throws IOException {
        Files.createDirectories(file.getParent());
        boolean fresh = !Files.exists(lockFile);
        HERE.lock();
        FileChannel c = null;
        try {
            c = FileChannel.open(lockFile, StandardOpenOption.CREATE, StandardOpenOption.WRITE);
            if (fresh) TeachLog.ownerOnly(lockFile);
            return new Held(c, c.lock());
        } catch (IOException | RuntimeException e) {
            HERE.unlock();
            if (c != null) c.close();
            throw e;
        }
    }

    private record Held(FileChannel channel, FileLock lock) implements AutoCloseable {
        @Override public void close() throws IOException {
            try (channel) {
                lock.close();
            } finally {
                HERE.unlock();
            }
        }
    }

    // ---------- signing in ----------

    /** Signs in and stores the tokens; tell gets the address that the person must open. */
    synchronized Map<String, Object> signIn(String given, Path extraCa, Duration wait, Consumer<String> tell) throws IOException {
        String site = site(given);
        String ca = extraCa == null ? "" : Files.readString(extraCa, StandardCharsets.US_ASCII);
        HttpClient http = client(ca);
        Map<String, Object> resource = getJson(http, site + "/.well-known/oauth-protected-resource/mcp");
        need((site + "/mcp").equals(resource.get("resource")) && resource.get("authorization_servers") instanceof List<?> l && l.size() == 1 && site.equals(l.get(0)));
        Map<String, Object> meta = getJson(http, site + "/.well-known/oauth-authorization-server");
        need(site.equals(meta.get("issuer")));
        for (String k : List.of("authorization_endpoint", "token_endpoint", "registration_endpoint")) need(String.valueOf(meta.get(k)).startsWith(site + "/"));
        need(meta.get("code_challenge_methods_supported") instanceof List<?> m && m.contains("S256"));

        String verifier = random(48), state = random(24);
        CompletableFuture<Map<String, String>> answer = new CompletableFuture<>();
        com.sun.net.httpserver.HttpServer back = com.sun.net.httpserver.HttpServer.create(new InetSocketAddress(InetAddress.getByAddress(new byte[] {127, 0, 0, 1}), 0), 4);
        back.createContext("/", ex -> {
            Map<String, String> q = ex.getRequestURI().getPath().equals("/callback") && ex.getRequestMethod().equals("GET") ? query(ex.getRequestURI().getRawQuery()) : Map.of();
            // an answer that is not ours is refused and does not end the wait
            boolean ours = state.equals(q.get("state")) && site.equals(q.get("iss")) && (q.containsKey("code") || q.containsKey("error"));
            boolean yes = ours && q.containsKey("code");
            byte[] page = page(ours ? yes ? "You are signed in" : "Cornerman was not connected" : "This is not an answer to your sign-in",
                ours ? "You can close this page and go back to the app." : "Nothing was changed.").getBytes(StandardCharsets.UTF_8);
            ex.getResponseHeaders().set("Content-Type", "text/html; charset=utf-8");
            ex.getResponseHeaders().set("Cache-Control", "no-store");
            ex.getResponseHeaders().set("Referrer-Policy", "no-referrer");
            ex.getResponseHeaders().set("Content-Security-Policy", "default-src 'none'; style-src 'unsafe-inline'; frame-ancestors 'none'");
            ex.sendResponseHeaders(ours ? 200 : 400, page.length);
            ex.getResponseBody().write(page);
            ex.close();
            if (ours) answer.complete(q);
        });
        back.start();
        try {
            String redirect = "http://127.0.0.1:" + back.getAddress().getPort() + "/callback";
            Map<String, Object> reg = new LinkedHashMap<>();
            reg.put("client_name", "Cornerman on " + HostIdentity.hostname());
            reg.put("redirect_uris", List.of(redirect));
            reg.put("grant_types", List.of("authorization_code", "refresh_token"));
            reg.put("response_types", List.of("code"));
            reg.put("token_endpoint_auth_method", "none");
            HttpResponse<InputStream> r = send(http, HttpRequest.newBuilder(URI.create(String.valueOf(meta.get("registration_endpoint"))))
                .header("Content-Type", "application/json").POST(HttpRequest.BodyPublishers.ofString(Json.write(reg))));
            Map<String, Object> made = json(r);
            if (r.statusCode() != 201 || !(made.get("client_id") instanceof String clientId)) throw new Trouble("REFUSED", "Cornerman did not register this computer (HTTP " + r.statusCode() + ")");
            Map<String, String> ask = new LinkedHashMap<>();
            ask.put("response_type", "code");
            ask.put("client_id", clientId);
            ask.put("redirect_uri", redirect);
            ask.put("scope", "cornerman");
            ask.put("state", state);
            ask.put("resource", site + "/mcp");
            ask.put("code_challenge", b64(sha256(verifier)));
            ask.put("code_challenge_method", "S256");
            tell.accept(meta.get("authorization_endpoint") + "?" + form(ask));
            log.info("account: waiting for the person to sign in at " + site);
            Map<String, String> q;
            try {
                q = answer.get(wait.toMillis(), TimeUnit.MILLISECONDS);
            } catch (TimeoutException e) {
                throw new Trouble("TIMED_OUT", "Nobody signed in within " + wait.toMinutes() + " minutes. Nothing was changed.");
            } catch (InterruptedException | java.util.concurrent.ExecutionException e) {
                throw new Trouble("STOPPED", "The sign-in was stopped. Nothing was changed.");
            }
            if (q.containsKey("error")) throw new Trouble("DENIED", "Cornerman was not connected: the answer on the Cornerman page was no.");
            Map<String, String> f = new LinkedHashMap<>();
            f.put("grant_type", "authorization_code");
            f.put("code", q.get("code"));
            f.put("client_id", clientId);
            f.put("redirect_uri", redirect);
            f.put("code_verifier", verifier);
            f.put("resource", site + "/mcp");
            Map<String, Object> a = new LinkedHashMap<>();
            a.put("endpoint", site);
            a.put("clientId", clientId);
            a.put("tokenEndpoint", meta.get("token_endpoint"));
            a.put("ca", ca);
            a.put("since", Instant.now().toString());
            HttpResponse<InputStream> t = token(http, a, f);
            if (t.statusCode() != 200 || !take(a, json(t))) throw new Trouble("REFUSED", "Cornerman gave no token (HTTP " + t.statusCode() + ")");
            Map<String, Object> before = null;
            try (Held h = hold()) {
                try { before = load(); } catch (IOException e) { /* it cannot be read, so it cannot be ended: it is replaced */ }
                store(a);
            }
            log.info("account: signed in at " + site);
            if (before != null) {                // SO07: the earlier access of this computer, now that the new one is there
                String code = revoke(before);
                log.info("account: the earlier access at Cornerman: " + (code.isEmpty() ? "ended" : "not ended, " + code));
            }
            return describe();
        } finally {
            back.stop(1);
        }
    }

    // ---------- the access token ----------

    /** A token to use now, renewed when it is spent; refused is one that Cornerman has just answered 401 to, or null. */
    String accessToken(String refused) throws IOException {
        Map<String, Object> a = load();
        if (a == null) throw notSignedIn();
        if (good(a, refused)) return String.valueOf(a.get("access"));
        try (Held h = hold()) {
            a = load(); // another program may have renewed it, or signed out, while this one waited
            if (a == null) throw notSignedIn();
            if (good(a, refused)) return String.valueOf(a.get("access"));
            if (Boolean.TRUE.equals(a.get("ended"))) throw ended();
            Map<String, String> f = new LinkedHashMap<>();
            f.put("grant_type", "refresh_token");
            f.put("refresh_token", String.valueOf(a.get("refresh")));
            f.put("client_id", String.valueOf(a.get("clientId")));
            f.put("resource", a.get("endpoint") + "/mcp");
            HttpResponse<InputStream> t = token(client(String.valueOf(a.get("ca"))), a, f);
            Map<String, Object> body = json(t);
            if (t.statusCode() == 400 || t.statusCode() == 401) {
                if ("invalid_grant".equals(body.get("error")) || "invalid_client".equals(body.get("error"))) {
                    a.put("ended", true);
                    a.put("access", "");
                    a.put("refresh", "");
                    store(a);
                    log.warn("account: Cornerman has ended the sign-in");
                    throw ended();
                }
            }
            if (t.statusCode() != 200 || !take(a, body)) throw new Trouble("NOT_AVAILABLE", "Cornerman cannot renew the sign-in now (HTTP " + t.statusCode() + "). Try again later.");
            store(a);
            log.info("account: sign-in renewed");
            return String.valueOf(a.get("access"));
        }
    }

    private static boolean good(Map<String, Object> a, String refused) {
        String t = String.valueOf(a.get("access"));
        return !t.isEmpty() && !t.equals(refused) && a.get("until") instanceof Long u && Instant.now().getEpochSecond() < u - 30;
    }

    private static boolean take(Map<String, Object> a, Map<String, Object> t) {
        if (!(t.get("access_token") instanceof String x) || !(t.get("refresh_token") instanceof String y) || !"Bearer".equalsIgnoreCase(String.valueOf(t.get("token_type")))) return false;
        if (!x.matches("[A-Za-z0-9._~+/=-]{8,8192}")) return false;
        long s = t.get("expires_in") instanceof Long n && n > 0 ? n : 3600;
        a.put("access", x);
        a.put("refresh", y);
        a.put("until", Instant.now().getEpochSecond() + s);
        return true;
    }

    private HttpResponse<InputStream> token(HttpClient http, Map<String, Object> a, Map<String, String> f) throws IOException {
        return send(http, HttpRequest.newBuilder(URI.create(String.valueOf(a.get("tokenEndpoint"))))
            .header("Content-Type", "application/x-www-form-urlencoded").POST(HttpRequest.BodyPublishers.ofString(form(f))));
    }

    // ---------- the wire ----------

    /** https://host[:port], and nothing else: no user, path, query or fragment. */
    static String site(String given) throws Trouble {
        URI u;
        try {
            u = URI.create(given.strip());
        } catch (IllegalArgumentException e) {
            throw new Trouble("BAD_ADDRESS", "This is not a web address.");
        }
        String path = u.getRawPath() == null ? "" : u.getRawPath();
        if (!"https".equalsIgnoreCase(u.getScheme()) || u.getHost() == null || u.getRawUserInfo() != null || !(path.isEmpty() || path.equals("/")) || u.getRawQuery() != null || u.getRawFragment() != null) {
            throw new Trouble("BAD_ADDRESS", "Give the address of your Cornerman, such as https://cornerman.rasenfalcon.com. It must be https.");
        }
        return "https://" + u.getHost().toLowerCase(java.util.Locale.ROOT) + (u.getPort() < 0 || u.getPort() == 443 ? "" : ":" + u.getPort());
    }

    private static void need(boolean ok) throws Trouble {
        if (!ok) throw new Trouble("NOT_CORNERMAN", "The answer from this address is not that of a Cornerman, or it names another site. Nothing was changed.");
    }

    /** An extra CA is added to the computer's own; nothing is ever taken away from the checks. */
    static HttpClient client(String extraCaPem) throws IOException {
        HttpClient.Builder b = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(10)).followRedirects(HttpClient.Redirect.NEVER).version(HttpClient.Version.HTTP_1_1);
        if (extraCaPem != null && !extraCaPem.isBlank()) {
            try {
                KeyStore ks = KeyStore.getInstance(KeyStore.getDefaultType());
                ks.load(null, null);
                TrustManagerFactory own = TrustManagerFactory.getInstance(TrustManagerFactory.getDefaultAlgorithm());
                own.init((KeyStore) null);
                int n = 0;
                for (TrustManager t : own.getTrustManagers()) if (t instanceof X509TrustManager x) for (X509Certificate c : x.getAcceptedIssuers()) ks.setCertificateEntry("own" + n++, c);
                for (Certificate c : CertificateFactory.getInstance("X.509").generateCertificates(new ByteArrayInputStream(extraCaPem.getBytes(StandardCharsets.US_ASCII)))) ks.setCertificateEntry("extra" + n++, c);
                TrustManagerFactory all = TrustManagerFactory.getInstance(TrustManagerFactory.getDefaultAlgorithm());
                all.init(ks);
                SSLContext s = SSLContext.getInstance("TLS");
                s.init(null, all.getTrustManagers(), null);
                b.sslContext(s);
            } catch (GeneralSecurityException e) {
                throw new IOException("the extra CA cannot be used");
            }
        }
        return b.build();
    }

    static HttpResponse<InputStream> send(HttpClient http, HttpRequest.Builder b) throws Trouble { return send(http, b, Duration.ofSeconds(120)); }

    static HttpResponse<InputStream> send(HttpClient http, HttpRequest.Builder b, Duration most) throws Trouble {
        try {
            return http.send(b.timeout(most).build(), HttpResponse.BodyHandlers.ofInputStream());
        } catch (ConnectException | HttpConnectTimeoutException | javax.net.ssl.SSLHandshakeException e) {
            throw new Trouble("NOT_REACHED", e instanceof javax.net.ssl.SSLHandshakeException
                ? "The certificate of this Cornerman could not be checked, so nothing was sent."
                : "Cornerman cannot be reached. Check the network and the address. Nothing was sent.");
        } catch (IOException e) {
            throw new Trouble("UNCERTAIN", "The connection to Cornerman broke. The message may have arrived, so it was not sent again. Look before you repeat it.");
        } catch (InterruptedException e) {
            Thread.currentThread().interrupt();
            throw new Trouble("STOPPED", "Stopped.");
        }
    }

    private static Map<String, Object> getJson(HttpClient http, String url) throws IOException {
        HttpResponse<InputStream> r = send(http, HttpRequest.newBuilder(URI.create(url)).header("Accept", "application/json").GET());
        Map<String, Object> m = json(r);
        need(r.statusCode() == 200);
        return m;
    }

    @SuppressWarnings("unchecked")
    private static Map<String, Object> json(HttpResponse<InputStream> r) throws IOException {
        try (InputStream in = r.body()) {
            byte[] b = in.readNBytes(MAX_ANSWER + 1);
            if (b.length <= MAX_ANSWER && Json.parse(new String(b, StandardCharsets.UTF_8)) instanceof Map<?, ?> m) return (Map<String, Object>) m;
        } catch (RuntimeException | StackOverflowError e) { /* not JSON */ }
        return Map.of();
    }

    // ---------- small things ----------

    private static String random(int n) {
        byte[] b = new byte[n];
        new SecureRandom().nextBytes(b);
        return b64(b);
    }

    private static String b64(byte[] b) { return Base64.getUrlEncoder().withoutPadding().encodeToString(b); }

    private static byte[] sha256(String s) throws IOException {
        try {
            return MessageDigest.getInstance("SHA-256").digest(s.getBytes(StandardCharsets.US_ASCII));
        } catch (GeneralSecurityException e) {
            throw new IOException(e);
        }
    }

    static String form(Map<String, String> f) {
        StringBuilder s = new StringBuilder();
        f.forEach((k, v) -> s.append(s.isEmpty() ? "" : "&").append(k).append('=').append(URLEncoder.encode(v, StandardCharsets.UTF_8)));
        return s.toString();
    }

    /** A name given twice makes the whole answer not ours. */
    static Map<String, String> query(String raw) {
        Map<String, String> m = new LinkedHashMap<>();
        if (raw == null) return m;
        for (String p : Arrays.asList(raw.split("&"))) {
            int i = p.indexOf('=');
            if (i < 1) continue;
            try {
                if (m.put(p.substring(0, i), URLDecoder.decode(p.substring(i + 1), StandardCharsets.UTF_8)) != null) return Map.of();
            } catch (IllegalArgumentException e) {
                return Map.of();
            }
        }
        return m;
    }

    private static String page(String title, String text) {
        return "<!doctype html><html lang=en><meta charset=utf-8><meta name=viewport content='width=device-width'><title>" + title + "</title>"
            + "<style>:root{color-scheme:light dark}body{font:17px/1.5 system-ui,sans-serif;max-width:30rem;margin:18vh auto;padding:0 1.5rem}h1{font-size:1.6rem;margin:0 0 .4rem}</style>"
            + "<h1>" + title + "</h1><p>" + text + "</p></html>";
    }
}
