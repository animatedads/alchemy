/* Cornerman Teach client. Architecture: Tom Dyer. Coding: Claude (Opus 5.5), 19 Dec 2026; dev14 send order Claude (Fable 5.2), 23 Dec 2026. */
package org.rasenfalcon.cornerman.teach;

import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.WebSocket;
import java.util.LinkedHashMap;
import java.util.Map;
import java.util.concurrent.CompletableFuture;
import java.util.concurrent.CompletionStage;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.TimeUnit;
import java.util.concurrent.atomic.AtomicLong;
import java.util.function.BiConsumer;

/**
 * A small Chrome DevTools protocol client on the JDK's own WebSocket (java.net.http): commands
 * with ids, replies matched by id, events to one listener. Flattened sessions (Target.attachToTarget
 * with flatten) carry a sessionId on each message. No library: one less dependency to pin.
 */
public final class DevTools implements AutoCloseable {
    private volatile WebSocket ws;
    private final AtomicLong ids = new AtomicLong();
    private final Map<Long, CompletableFuture<Map<String, Object>>> waiting = new ConcurrentHashMap<>();
    private volatile BiConsumer<String, Map<String, Object>> events = (m, p) -> { };
    private final Object sendLock = new Object();

    private DevTools() { }

    public static DevTools connect(String wsUrl) throws Exception {
        DevTools dt = new DevTools();
        StringBuilder frame = new StringBuilder();
        WebSocket.Listener l = new WebSocket.Listener() {
            @Override
            public CompletionStage<?> onText(WebSocket w, CharSequence data, boolean last) {
                frame.append(data);
                if (last) {
                    String msg = frame.toString();
                    frame.setLength(0);
                    dt.dispatch(msg);
                }
                w.request(1);
                return null;
            }

            @Override
            public CompletionStage<?> onClose(WebSocket w, int code, String reason) {
                dt.waiting.values().forEach(f -> f.completeExceptionally(new IllegalStateException("closed")));
                return null;
            }
        };
        // no proxy for the browser on this machine
        HttpClient http = HttpClient.newBuilder().proxy(HttpClient.Builder.NO_PROXY).build();
        dt.ws = http.newWebSocketBuilder().buildAsync(URI.create(wsUrl), l).get(15, TimeUnit.SECONDS);
        return dt;
    }

    public void onEvent(BiConsumer<String, Map<String, Object>> listener) { events = listener; }

    @SuppressWarnings("unchecked")
    private void dispatch(String msg) {
        Map<String, Object> m = (Map<String, Object>) Json.parse(msg);
        Object id = m.get("id");
        if (id instanceof Long n) {
            CompletableFuture<Map<String, Object>> f = waiting.remove(n);
            if (f != null) {
                if (m.containsKey("error")) f.completeExceptionally(new IllegalStateException(Json.write(m.get("error"))));
                else f.complete((Map<String, Object>) m.getOrDefault("result", Map.of()));
            }
            return;
        }
        Map<String, Object> params = (Map<String, Object>) m.getOrDefault("params", new LinkedHashMap<>());
        if (m.get("sessionId") != null) params = new LinkedHashMap<>(params);
        if (m.get("sessionId") != null) params.put("_sessionId", m.get("sessionId"));
        try {
            events.accept(String.valueOf(m.get("method")), params);
        } catch (RuntimeException e) {
            // a listener failure must not stop the reader
        }
    }

    public CompletableFuture<Map<String, Object>> send(String sessionId, String method, Map<String, Object> params) {
        long id = ids.incrementAndGet();
        Map<String, Object> m = new LinkedHashMap<>();
        m.put("id", id);
        m.put("method", method);
        m.put("params", params == null ? new LinkedHashMap<>() : params);
        if (sessionId != null) m.put("sessionId", sessionId);
        CompletableFuture<Map<String, Object>> f = new CompletableFuture<>();
        waiting.put(id, f);
        String text = Json.write(m);
        // dev14 (DT01, Claude (Fable 5.2)): java.net.http.WebSocket refuses a send while another is pending. Until dev13
        // the refusal was ignored, so a command sent by a second thread at that moment was dropped without a word and
        // its caller waited out the time limit. Sends now go one at a time, and a send that fails says so.
        synchronized (sendLock) {
            try {
                ws.sendText(text, true).get(15, TimeUnit.SECONDS);
            } catch (Exception e) {
                waiting.remove(id);
                f.completeExceptionally(new IllegalStateException("DevTools command not sent: " + method, e));
            }
        }
        return f;
    }

    public Map<String, Object> call(String sessionId, String method, Map<String, Object> params) throws Exception {
        return send(sessionId, method, params).get(15, TimeUnit.SECONDS);
    }

    @Override
    public void close() {
        try { ws.sendClose(WebSocket.NORMAL_CLOSURE, "bye").get(3, TimeUnit.SECONDS); } catch (Exception ignored) { /* gone */ }
    }

    public static Map<String, Object> params(Object... kv) {
        Map<String, Object> m = new LinkedHashMap<>();
        for (int i = 0; i + 1 < kv.length; i += 2) m.put(String.valueOf(kv[i]), kv[i + 1]);
        return m;
    }
}
