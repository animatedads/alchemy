/* Cornerman Teach client. Architecture: Tom Dyer. Coding: Claude (Opus 5.5), 19 Dec 2026. */
package org.rasenfalcon.cornerman.teach;

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.attribute.PosixFilePermissions;
import java.time.Instant;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;

/**
 * Captures waiting for the user's review and for upload to Cornerman. A capture is not a lesson:
 * it becomes one only when the user seals it on the user channel. dev1 writes the outbox; pairing
 * and upload to Cornerman come with the Cornerman-side package.
 */
public final class Outbox {
    public static final String SCHEMA = "cornerman.teach.capture/1";
    private final Path dir;

    public Outbox(Path dir) { this.dir = dir; }

    public static Path defaultDir() {
        return Path.of(System.getProperty("user.home"), ".cornerman-teach", "outbox");
    }

    public Map<String, Object> capture(String kind, List<Map<String, Object>> steps, Map<String, Object> extra) {
        Map<String, Object> m = new LinkedHashMap<>();
        m.put("schema", SCHEMA);
        m.put("id", UUID.randomUUID().toString());
        m.put("kind", kind);
        m.put("capturedAt", Instant.now().toString());
        m.put("taughtBy", "stated-by-user");
        m.put("status", "CAPTURED_NOT_SEALED");
        m.put("client", "cornerman_teach_client 0.1-dev2");
        if (extra != null) m.putAll(extra);
        m.put("steps", new java.util.ArrayList<Object>(steps));
        return m;
    }

    public Path write(Map<String, Object> capture) throws IOException {
        Files.createDirectories(dir);
        Path f = dir.resolve(capture.get("id") + ".json");
        Files.writeString(f, Json.write(capture) + "\n", StandardCharsets.UTF_8);
        try {
            Files.setPosixFilePermissions(f, PosixFilePermissions.fromString("rw-------"));
        } catch (UnsupportedOperationException ignored) { /* Windows: user profile ACLs apply */ }
        return f;
    }
}
