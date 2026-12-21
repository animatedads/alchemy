/* Cornerman Teach client. Architecture: Tom Dyer. Coding: Claude (Opus 5.5), 19 Dec 2026. */
package org.rasenfalcon.cornerman.teach;

import java.io.BufferedInputStream;
import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;
import java.net.InetAddress;
import java.net.ServerSocket;
import java.net.Socket;
import java.net.SocketTimeoutException;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.SecureRandom;
import java.util.Base64;
import java.util.LinkedHashMap;
import java.util.Locale;
import java.util.Map;
import java.util.concurrent.atomic.AtomicBoolean;

/**
 * The local server behind Teach Terminal (sphere cornerman-teach, ct.terminal).
 * A local web server with a shell behind it is a remote-code-execution hole unless closed, so:
 * 127.0.0.1 only, a random port, a per-launch token required on the WebSocket, Host must be
 * 127.0.0.1:port (DNS rebinding), Origin must be its own page (any other site in the browser is
 * refused), no CORS, one session per launch, an idle timeout, and it stops when the page closes.
 * Refusing to run as root or Administrator is Privilege's job, checked before start (TT11-TT14).
 */
public final class LocalServer implements AutoCloseable {

    /** What the server does with an accepted session. */
    public interface Session {
        void run(WebSocketConn ws) throws IOException;
    }

    private final ServerSocket server;
    private final String token;
    private final Map<String, byte[]> pages;
    private final Session session;
    private final long idleMillis;
    private final AtomicBoolean busy = new AtomicBoolean();
    private final TeachLog log;
    private volatile boolean stopped;
    private volatile long lastActivity = System.currentTimeMillis();

    public LocalServer(Map<String, byte[]> pages, Session session, long idleMillis, TeachLog log) throws IOException {
        this.server = new ServerSocket(0, 8, InetAddress.getByName("127.0.0.1"));
        byte[] t = new byte[32];
        new SecureRandom().nextBytes(t);
        this.token = Base64.getUrlEncoder().withoutPadding().encodeToString(t);
        this.pages = pages;
        this.session = session;
        this.idleMillis = idleMillis;
        this.log = log;
    }

    public int port() { return server.getLocalPort(); }

    /** The token travels in the URL fragment, which a browser never sends to the server. */
    public String launchUrl() { return "http://127.0.0.1:" + port() + "/#t=" + token; }

    String tokenForTests() { return token; }

    public void serveForever() {
        try {
            server.setSoTimeout(1000);
            while (!stopped) {
                Socket s;
                try {
                    s = server.accept();
                } catch (SocketTimeoutException e) {
                    if (!busy.get() && System.currentTimeMillis() - lastActivity > idleMillis) {
                        log.info("idle timeout reached; stopping");
                        break;
                    }
                    continue;
                }
                lastActivity = System.currentTimeMillis();
                Thread th = new Thread(() -> handle(s), "teach-http");
                th.setDaemon(true);
                th.start();
            }
        } catch (IOException e) {
            if (!stopped) log.error("server failed: " + e);
        } finally {
            close();
        }
    }

    private void handle(Socket s) {
        try (s) {
            s.setSoTimeout(30_000);
            InputStream in = new BufferedInputStream(s.getInputStream());
            OutputStream out = s.getOutputStream();
            Request r = Request.read(in);
            if (r == null) return;
            String self = "127.0.0.1:" + port();
            if (!self.equals(r.headers.get("host"))) {
                log.warn("refused: Host '" + r.headers.get("host") + "' is not " + self);
                respond(out, 421, "text/plain", "wrong host\n".getBytes(StandardCharsets.UTF_8));
                return;
            }
            String path = r.target.contains("?") ? r.target.substring(0, r.target.indexOf('?')) : r.target;
            if (path.equals("/ws")) {
                upgrade(s, in, out, r);
                return;
            }
            if (!r.method.equals("GET")) {
                respond(out, 405, "text/plain", "GET only\n".getBytes(StandardCharsets.UTF_8));
                return;
            }
            byte[] page = pages.get(path.equals("/") ? "/index.html" : path);
            if (page == null) {
                respond(out, 404, "text/plain", "not found\n".getBytes(StandardCharsets.UTF_8));
                return;
            }
            String type = path.endsWith(".js") ? "text/javascript; charset=utf-8" : path.endsWith(".css") ? "text/css; charset=utf-8"
                : path.endsWith(".woff2") ? "font/woff2" : "text/html; charset=utf-8";
            respond(out, 200, type, page);
        } catch (IOException e) {
            log.warn("connection ended: " + e.getMessage());
        }
    }

    private void upgrade(Socket s, InputStream in, OutputStream out, Request r) throws IOException {
        String origin = r.headers.get("origin");
        String own = "http://127.0.0.1:" + port();
        if (!own.equals(origin)) {
            log.warn("refused WebSocket: Origin '" + origin + "' is not " + own);
            respond(out, 403, "text/plain", "wrong origin\n".getBytes(StandardCharsets.UTF_8));
            return;
        }
        String given = query(r.target).getOrDefault("t", "");
        if (!MessageDigest.isEqual(given.getBytes(StandardCharsets.UTF_8), token.getBytes(StandardCharsets.UTF_8))) {
            log.warn("refused WebSocket: launch token missing or wrong");
            respond(out, 403, "text/plain", "token\n".getBytes(StandardCharsets.UTF_8));
            return;
        }
        String key = r.headers.get("sec-websocket-key");
        if (key == null || !"websocket".equalsIgnoreCase(r.headers.getOrDefault("upgrade", ""))) {
            respond(out, 400, "text/plain", "not a websocket request\n".getBytes(StandardCharsets.UTF_8));
            return;
        }
        if (!busy.compareAndSet(false, true)) {
            log.warn("refused WebSocket: one session per launch");
            respond(out, 409, "text/plain", "session already open\n".getBytes(StandardCharsets.UTF_8));
            return;
        }
        String head = "HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\nConnection: Upgrade\r\n"
            + "Sec-WebSocket-Accept: " + WebSocketConn.acceptKey(key) + "\r\n\r\n";
        out.write(head.getBytes(StandardCharsets.US_ASCII));
        out.flush();
        s.setSoTimeout(0);
        log.info("session opened");
        WebSocketConn ws = new WebSocketConn(in, out);
        try {
            session.run(ws);
        } finally {
            ws.close();
            log.info("session closed; page gone, stopping");
            close();
        }
    }

    static Map<String, String> query(String target) {
        Map<String, String> m = new LinkedHashMap<>();
        int q = target.indexOf('?');
        if (q < 0) return m;
        for (String kv : target.substring(q + 1).split("&")) {
            int e = kv.indexOf('=');
            if (e > 0) m.put(kv.substring(0, e), java.net.URLDecoder.decode(kv.substring(e + 1), StandardCharsets.UTF_8));
        }
        return m;
    }

    private static void respond(OutputStream out, int code, String type, byte[] body) throws IOException {
        String reason = switch (code) {
            case 200 -> "OK"; case 400 -> "Bad Request"; case 403 -> "Forbidden"; case 404 -> "Not Found";
            case 405 -> "Method Not Allowed"; case 409 -> "Conflict"; case 421 -> "Misdirected Request";
            default -> "Error";
        };
        String head = "HTTP/1.1 " + code + " " + reason + "\r\nContent-Type: " + type + "\r\nContent-Length: " + body.length
            + "\r\nCache-Control: no-store\r\nX-Content-Type-Options: nosniff\r\nX-Frame-Options: DENY\r\n"
            + "Content-Security-Policy: default-src 'self'; style-src 'self' 'unsafe-inline'; connect-src ws://127.0.0.1:*; frame-ancestors 'none'\r\n"
            + "Connection: close\r\n\r\n";
        out.write(head.getBytes(StandardCharsets.US_ASCII));
        out.write(body);
        out.flush();
    }

    public void stop() { stopped = true; }

    @Override
    public void close() {
        stopped = true;
        try { server.close(); } catch (IOException ignored) { /* already closed */ }
    }

    /** One HTTP request line and its headers; header names lower-cased. */
    static final class Request {
        String method;
        String target;
        final Map<String, String> headers = new LinkedHashMap<>();

        static Request read(InputStream in) throws IOException {
            String line = line(in);
            if (line == null || line.isEmpty()) return null;
            String[] p = line.split(" ");
            if (p.length != 3) return null;
            Request r = new Request();
            r.method = p[0];
            r.target = p[1];
            int n = 0;
            while ((line = line(in)) != null && !line.isEmpty()) {
                if (++n > 100) throw new IOException("too many headers");
                int c = line.indexOf(':');
                if (c > 0) r.headers.put(line.substring(0, c).trim().toLowerCase(Locale.ROOT), line.substring(c + 1).trim());
            }
            return r;
        }

        private static String line(InputStream in) throws IOException {
            StringBuilder sb = new StringBuilder();
            int b;
            while ((b = in.read()) >= 0) {
                if (b == '\n') break;
                if (b != '\r') sb.append((char) b);
                if (sb.length() > 8192) throw new IOException("header line too long");
            }
            return b < 0 && sb.length() == 0 ? null : sb.toString();
        }
    }
}
