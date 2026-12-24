/* Cornerman Teach client. Architecture: Tom Dyer. Coding: Claude (Opus 5.5), 19 Dec 2026. */
package org.rasenfalcon.cornerman.teach;

import java.io.IOException;
import java.util.LinkedHashMap;
import java.util.Map;

/**
 * The Library page's session on the local server: review, edit, approve, delete, export and sync,
 * all offline except "sync now", which does nothing until the device is paired (TT28).
 * Page to client: {type: list | open | edit | approve | delete | export | rebase | sync, id, ops}.
 * Client to page: {type: list, lessons} {type: lesson, id, state, lesson} {type: error, text} {type: sync, ...}.
 */
public final class LibrarySession implements LocalServer.Session {
    private final Library library;
    private final SyncClient sync;
    private final TeachLog log;

    public LibrarySession(Library library, SyncClient sync, TeachLog log) {
        this.library = library;
        this.sync = sync;
        this.log = log;
    }

    @Override
    @SuppressWarnings("unchecked")
    public void run(WebSocketConn ws) throws IOException {
        sendList(ws);
        String msg;
        while ((msg = ws.readText()) != null) {
            Object parsed;
            try { parsed = Json.parse(msg); } catch (RuntimeException e) { continue; }
            if (!(parsed instanceof Map<?, ?> raw)) continue;
            Map<String, Object> m = (Map<String, Object>) raw;
            String id = m.get("id") == null ? null : String.valueOf(m.get("id"));
            try {
                switch (String.valueOf(m.get("type"))) {
                    case "list" -> sendList(ws);
                    case "open" -> sendLesson(ws, id);
                    case "edit" -> { library.edit(id, (Map<String, Object>) m.get("ops")); sendLesson(ws, id); sendList(ws); }
                    case "takeout" -> { String fresh = library.takeOutKeptOut(id); sendLesson(ws, fresh); sendList(ws); }
                    case "reportOk" -> { library.clearAgentReport(id); sendLesson(ws, id); }
                    case "forget" -> { library.learned().forget(String.valueOf(m.get("heard"))); sendList(ws); }
                    case "forgetAll" -> { library.learned().forgetAll(); sendList(ws); }
                    case "approve" -> { library.approve(id); sendLesson(ws, id); sendList(ws); }
                    case "rebase" -> { library.rebaseOnServer(id); sendLesson(ws, id); sendList(ws); }
                    case "delete" -> { library.delete(id); sendList(ws); }
                    case "export" -> send(ws, "export", Map.of("id", id, "export", library.exportForAgents(id)));
                    case "sync" -> { send(ws, "sync", sync.syncOnce()); sendList(ws); }
                    default -> log.warn("library page: unknown message");
                }
            } catch (RuntimeException e) {
                send(ws, "error", Map.of("text", String.valueOf(e.getMessage())));
            }
        }
    }

    private void sendList(WebSocketConn ws) throws IOException {
        send(ws, "list", Map.of("lessons", library.list(), "device", library.device().deviceId(), "queued", library.queue().size(),
            "learned", library.learned().pairs(), "connect", LocalMcp.connect()));
    }

    private void sendLesson(WebSocketConn ws, String id) throws IOException {
        Map<String, Object> st = new LinkedHashMap<>(library.state(id));
        st.remove("approved");
        Map<String, Object> body = new LinkedHashMap<>(Map.of("id", id, "state", st, "lesson", library.lesson(id), "keepOut", library.keepOutBroken(id)));
        Map<String, Object> report = library.agentReport(id);
        if (report != null) body.put("report", report);
        send(ws, "lesson", body);
    }

    private static void send(WebSocketConn ws, String type, Map<String, Object> body) throws IOException {
        Map<String, Object> m = new LinkedHashMap<>();
        m.put("type", type);
        m.putAll(body);
        ws.sendText(Json.write(m));
    }
}
