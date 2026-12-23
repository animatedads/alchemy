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
 * Where captures go. In the product (dev3) every capture goes into the encrypted offline Library as
 * version 1 of a lesson; nothing is written in plain text. The plain-file form remains for tests only.
 * A capture is not a lesson until the user approves it, and not sealed until Cornerman seals it.
 */
public final class Outbox {
    public static final String SCHEMA = "cornerman.teach.capture/1";
    private final Path dir;
    private final Library library;

    /** Plain files in a folder: tests only. */
    public Outbox(Path dir) { this.dir = dir; this.library = null; }

    /** The product: captures go into the encrypted library. */
    public Outbox(Library library) { this.dir = null; this.library = library; }

    private final Learned inMemory = new Learned();

    /** dev13: words learned from corrections; the plain-file form keeps them in memory. */
    Learned learned() { return library == null ? inMemory : library.learned(); }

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
        m.put("client", "cornerman_teach_client 0.1-dev3");
        if (extra != null) m.putAll(extra);
        m.put("steps", new java.util.ArrayList<Object>(steps));
        return m;
    }

    public Path write(Map<String, Object> capture) throws IOException {
        if (library != null) return library.dir().resolve(library.importCapture(capture));
        Files.createDirectories(dir);
        Path f = dir.resolve(capture.get("id") + ".json");
        Files.writeString(f, Json.write(capture) + "\n", StandardCharsets.UTF_8);
        try {
            Files.setPosixFilePermissions(f, PosixFilePermissions.fromString("rw-------"));
        } catch (UnsupportedOperationException ignored) { /* Windows: user profile ACLs apply */ }
        return f;
    }
}
