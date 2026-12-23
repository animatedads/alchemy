/* Cornerman Teach client. Architecture: Tom Dyer. Coding: Claude (Opus 5.5), 19 Dec 2026. */
package org.rasenfalcon.cornerman.teach;

import java.io.IOException;
import java.io.PrintStream;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.StandardOpenOption;
import java.time.Instant;

/**
 * The client's running log, so a run is never a black box. One line per event:
 * time, level, component, message. On the estate the same lines are meant to be pumped into
 * oorexx_logging; the client itself carries no ooRexx (decision C1), so it writes a plain file.
 * Never logs recorded values, typed input or terminal output: only what happened.
 */
public final class TeachLog {
    private final Path file;
    private final PrintStream echo;
    private final String component;

    public TeachLog(Path file, PrintStream echo, String component) {
        this.file = file;
        this.echo = echo;
        this.component = component;
    }

    /** The client's folder and files are the user's alone (no effect on Windows, where profile ACLs apply). */
    static void ownerOnly(Path f) {
        try {
            // a folder needs its execute bit to be entered: rwx for the owner, nothing for anyone else
            java.nio.file.Files.setPosixFilePermissions(f, java.nio.file.attribute.PosixFilePermissions.fromString(
                java.nio.file.Files.isDirectory(f) ? "rwx------" : "rw-------"));
            java.nio.file.Files.setPosixFilePermissions(f.getParent(), java.nio.file.attribute.PosixFilePermissions.fromString("rwx------"));
        } catch (UnsupportedOperationException | IOException ignored) { /* not POSIX */ }
    }

    public void info(String m) { line("INFO", m); }

    public void warn(String m) { line("WARN", m); }

    public void error(String m) { line("ERROR", m); }

    private synchronized void line(String level, String m) {
        String l = Instant.now() + " " + level + " " + component + " " + m;
        if (echo != null) echo.println(l);
        if (file != null) {
            try {
                Files.createDirectories(file.getParent());
                boolean fresh = !Files.exists(file);
                Files.writeString(file, l + System.lineSeparator(), StandardCharsets.UTF_8,
                    StandardOpenOption.CREATE, StandardOpenOption.APPEND);
                if (fresh) ownerOnly(file);
            } catch (IOException e) {
                if (echo != null) echo.println("log file unwritable: " + e.getMessage());
            }
        }
    }
}
