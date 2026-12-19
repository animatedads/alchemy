/* Cornerman Teach client. Architecture: Tom Dyer. Coding: Claude (Opus 5.5), 19 Dec 2026. */
package org.rasenfalcon.cornerman.teach;

import java.io.ByteArrayOutputStream;
import java.io.EOFException;
import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.util.Base64;

/**
 * Server side of RFC 6455, just enough for one local page: text frames, ping/pong, close.
 * The JDK's HttpServer has no WebSocket, and a library would be one more dependency to pin;
 * this is about 150 lines and is tested in TeachTests.
 */
public final class WebSocketConn {
    static final String GUID = "258EAFA5-E914-47DA-95CA-C5AB0DC85B11";
    static final int MAX_MESSAGE = 1 << 20;

    private final InputStream in;
    private final OutputStream out;
    private volatile boolean closed;

    public WebSocketConn(InputStream in, OutputStream out) {
        this.in = in;
        this.out = out;
    }

    public static String acceptKey(String clientKey) {
        try {
            MessageDigest sha1 = MessageDigest.getInstance("SHA-1");
            byte[] d = sha1.digest((clientKey.trim() + GUID).getBytes(StandardCharsets.US_ASCII));
            return Base64.getEncoder().encodeToString(d);
        } catch (Exception e) {
            throw new IllegalStateException(e);
        }
    }

    /** Reads the next complete text message; returns null when the peer closes. */
    public String readText() throws IOException {
        ByteArrayOutputStream msg = new ByteArrayOutputStream();
        int msgOp = -1;
        while (true) {
            int b0 = read();
            int b1 = read();
            boolean fin = (b0 & 0x80) != 0;
            int op = b0 & 0x0f;
            boolean masked = (b1 & 0x80) != 0;
            long len = b1 & 0x7f;
            if (len == 126) len = ((long) read() << 8) | read();
            else if (len == 127) {
                len = 0;
                for (int i = 0; i < 8; i++) len = (len << 8) | read();
            }
            if (!masked) throw new IOException("client frame not masked");
            if (len > MAX_MESSAGE || msg.size() + len > MAX_MESSAGE) throw new IOException("message too large");
            byte[] mask = { (byte) read(), (byte) read(), (byte) read(), (byte) read() };
            byte[] payload = new byte[(int) len];
            for (int i = 0; i < len; i++) payload[i] = (byte) (read() ^ mask[i & 3]);
            switch (op) {
                case 0x8 -> { close(); return null; }
                case 0x9 -> { frame(0xA, payload); continue; }
                case 0xA -> { continue; }
                case 0x1, 0x2 -> msgOp = op;
                case 0x0 -> { if (msgOp < 0) throw new IOException("continuation without start"); }
                default -> throw new IOException("bad opcode " + op);
            }
            msg.write(payload);
            if (fin) return msg.toString(StandardCharsets.UTF_8);
        }
    }

    public synchronized void sendText(String s) throws IOException {
        if (closed) throw new IOException("closed");
        frame(0x1, s.getBytes(StandardCharsets.UTF_8));
    }

    public synchronized void close() {
        if (closed) return;
        closed = true;
        try { frame(0x8, new byte[0]); } catch (IOException ignored) { /* peer already gone */ }
        try { out.close(); } catch (IOException ignored) { /* nothing more to do */ }
    }

    public boolean isClosed() { return closed; }

    private synchronized void frame(int op, byte[] p) throws IOException {
        out.write(0x80 | op);
        if (p.length < 126) out.write(p.length);
        else if (p.length < 65536) { out.write(126); out.write(p.length >>> 8); out.write(p.length & 0xff); }
        else {
            out.write(127);
            for (int i = 7; i >= 0; i--) out.write((int) (((long) p.length >>> (8 * i)) & 0xff));
        }
        out.write(p);
        out.flush();
    }

    private int read() throws IOException {
        int b = in.read();
        if (b < 0) throw new EOFException();
        return b;
    }
}
