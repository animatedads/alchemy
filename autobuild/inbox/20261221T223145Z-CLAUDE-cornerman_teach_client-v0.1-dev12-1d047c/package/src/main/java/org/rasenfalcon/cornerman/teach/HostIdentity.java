/* Cornerman Teach client. Architecture: Tom Dyer. Coding: Claude (Opus 5.5), 19 Dec 2026. */
package org.rasenfalcon.cornerman.teach;

import java.net.InetAddress;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.security.MessageDigest;
import java.util.HexFormat;
import java.util.LinkedHashMap;
import java.util.Map;

/**
 * Binds terminal lessons to the machine they were taught on: a path taught on host A is never
 * served as true for host B (TT20, enforced by Cornerman). The machine id itself never leaves
 * the client; only a SHA-256 of it does.
 */
public final class HostIdentity {
    private HostIdentity() {}

    public static Map<String, Object> current() {
        Map<String, Object> m = new LinkedHashMap<>();
        m.put("name", hostname());
        m.put("os", System.getProperty("os.name") + " " + System.getProperty("os.arch"));
        m.put("machineIdSha256", sha256(machineId()));
        return m;
    }

    static String hostname() {
        try {
            return InetAddress.getLocalHost().getHostName();
        } catch (Exception e) {
            String h = System.getenv("COMPUTERNAME");
            return h == null ? "unknown" : h;
        }
    }

    static String machineId() {
        if (Privilege.windows()) {
            try {
                return com.sun.jna.platform.win32.Advapi32Util.registryGetStringValue(
                    com.sun.jna.platform.win32.WinReg.HKEY_LOCAL_MACHINE,
                    "SOFTWARE\\Microsoft\\Cryptography", "MachineGuid");
            } catch (Throwable t) {
                return "windows-unknown:" + hostname();
            }
        }
        for (String p : new String[] {"/etc/machine-id", "/var/lib/dbus/machine-id"}) {
            try {
                String s = Files.readString(Path.of(p), StandardCharsets.UTF_8).strip();
                if (!s.isEmpty()) return s;
            } catch (Exception ignored) { /* try the next */ }
        }
        return "unknown:" + hostname();
    }

    static String sha256(String s) {
        try {
            return HexFormat.of().formatHex(MessageDigest.getInstance("SHA-256").digest(s.getBytes(StandardCharsets.UTF_8)));
        } catch (Exception e) {
            throw new IllegalStateException(e);
        }
    }
}
