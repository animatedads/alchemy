/* Cornerman Teach client. Architecture: Tom Dyer. Coding: Claude (Opus 5.5), 19 Dec 2026. */
package org.rasenfalcon.cornerman.teach;

import java.io.IOException;
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.time.Duration;
import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.Map;
import java.util.Set;

/**
 * Sends the queue to Cornerman when the device is paired and online (addendum D4, TT32).
 * Protocol cornerman.teach.sync/1: POST {endpoint}/teach/sync with a queued entry as it was written;
 * answers ACCEPTED, ALREADY_HAVE, SEALED, REFUSED {reason}, CONFLICT {head}; POST /teach/erase answers ERASED.
 * An entry is sent exactly as stored, so a resend after a cut connection (UNCERTAIN) carries the same id
 * and digest. A final answer removes the entry: it is never sent again. Without pairing nothing is sent
 * and no connection is made (TT28).
 */
public final class SyncClient {
    /** The wire; HTTPS in the product, a contract test double in tests. */
    public interface Transport {
        Map<String, Object> post(String path, Map<String, Object> body) throws IOException;
    }

    private final Library library;
    private final TeachLog log;
    private final Transport transport;

    public SyncClient(Library library, TeachLog log, Transport transport) {
        this.library = library;
        this.log = log;
        this.transport = transport;
    }

    /** The pairing file written when the device is paired: {endpoint, token}. Absent means not paired. */
    @SuppressWarnings("unchecked")
    public static Transport pairedTransport(Path base) throws IOException {
        Path f = base.resolve("pairing.json");
        if (!Files.exists(f)) return null;
        Map<String, Object> p = (Map<String, Object>) Json.parse(Files.readString(f));
        String endpoint = String.valueOf(p.get("endpoint"));
        if (!endpoint.startsWith("https://")) throw new IOException("pairing endpoint must be https");
        String token = String.valueOf(p.get("token"));
        return https(endpoint, token);
    }

    /** HTTPS POST of JSON to {endpoint}{path}; with a token as Bearer, without one for pairing only. */
    @SuppressWarnings("unchecked")
    public static Transport https(String endpoint, String token) throws IOException {
        if (!endpoint.startsWith("https://")) throw new IOException("Cornerman endpoint must be https");
        HttpClient http = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(10)).build();
        return (path, body) -> {
            HttpRequest.Builder b = HttpRequest.newBuilder(URI.create(endpoint + path)).timeout(Duration.ofSeconds(30))
                .header("Content-Type", "application/json");
            if (token != null) b.header("Authorization", "Bearer " + token);
            HttpRequest r = b.POST(HttpRequest.BodyPublishers.ofString(Json.write(body), StandardCharsets.UTF_8)).build();
            try {
                HttpResponse<String> resp = http.send(r, HttpResponse.BodyHandlers.ofString(StandardCharsets.UTF_8));
                if (resp.statusCode() != 200) throw new IOException("HTTP " + resp.statusCode());
                return (Map<String, Object>) Json.parse(resp.body());
            } catch (InterruptedException e) {
                Thread.currentThread().interrupt();
                throw new IOException("interrupted");
            }
        };
    }

    /** One pass over the queue. Returns a summary; an UNCERTAIN entry stops its lesson until the next pass. */
    public Map<String, Object> syncOnce() throws IOException {
        Map<String, Object> sum = new LinkedHashMap<>();
        if (transport == null) {
            sum.put("status", "NOT_PAIRED");
            sum.put("queued", library.queue().size());
            return sum;
        }
        int sent = 0, finals = 0, uncertain = 0, held = 0;
        Set<String> blocked = new HashSet<>();
        for (Map<String, Object> e : library.queue()) {
            String id = String.valueOf(e.get("lessonId"));
            if (blocked.contains(id)) continue;
            if (Library.breaking(e)) { // dev11 (KO03): never sent; it carries what its own rule keeps out
                held++;
                blocked.add(id);
                log.warn("sync: " + id + " held back (KEEP_OUT_BROKEN)");
                continue;
            }
            Map<String, Object> wire = new LinkedHashMap<>(e);
            wire.remove("_file");
            Map<String, Object> reply;
            try {
                sent++;
                reply = transport.post("version".equals(e.get("type")) ? "/teach/sync" : "/teach/erase", wire);
            } catch (IOException ex) {
                uncertain++;
                blocked.add(id);
                log.warn("sync: " + id + " UNCERTAIN (" + ex.getMessage() + "); the same entry will be resent");
                continue;
            }
            if ("erase".equals(e.get("type"))) {
                if ("ERASED".equals(reply.get("status"))) { library.removeQueued(e); finals++; }
                continue;
            }
            library.answer(e, reply);
            library.removeQueued(e);
            finals++;
            if ("CONFLICT".equals(reply.get("status"))) blocked.add(id);
            log.info("sync: " + id + " version " + e.get("version") + " " + reply.get("status"));
        }
        sum.put("status", uncertain == 0 ? "DONE" : "PARTIAL");
        sum.put("sent", sent);
        sum.put("final", finals);
        sum.put("uncertain", uncertain);
        sum.put("held", held);
        sum.put("queued", library.queue().size());
        return sum;
    }
}
