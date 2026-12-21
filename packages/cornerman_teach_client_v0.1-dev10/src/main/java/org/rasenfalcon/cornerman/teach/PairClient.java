/* Cornerman Teach client. Architecture: Tom Dyer. Coding: Claude (Opus 5.5), 19 Dec 2026. */
package org.rasenfalcon.cornerman.teach;

import java.io.IOException;
import java.net.InetAddress;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.StandardCopyOption;
import java.time.Instant;
import java.util.LinkedHashMap;
import java.util.Map;

/**
 * Pairs this device with a Cornerman account (ct.policy; server expectations PR01-PR04).
 * The user asks for a one-time code on the signed-in Cornerman web page, then runs
 * {@code teach pair https://cornerman.example CODE}. The app sends the code and this device's Ed25519
 * public key to POST /teach/pair; Cornerman answers PAIRED with the device id and a bearer token, shown
 * once. The token goes to ~/.cornerman-teach/pairing.json (owner only) and nowhere else: not to the
 * screen, not to the log. The device id Cornerman computes must equal this device's own, or nothing is
 * written. The app's token can sync and erase this device's lessons; it cannot read lessons back.
 */
public final class PairClient {
    private PairClient() {}

    /** Pairs and writes pairing.json; returns {status, deviceId, profile} or {status: REFUSED, reason}. */
    public static Map<String, Object> pair(Library lib, Path base, String endpoint, String code,
                                           SyncClient.Transport anonymous, TeachLog log) throws IOException {
        Map<String, Object> out = new LinkedHashMap<>();
        if (!endpoint.startsWith("https://")) {
            out.put("status", "REFUSED");
            out.put("reason", "ENDPOINT_NOT_HTTPS");
            return out;
        }
        Map<String, Object> req = new LinkedHashMap<>();
        req.put("code", code.strip().toUpperCase(java.util.Locale.ROOT));
        req.put("publicKey", lib.device().publicKey());
        req.put("name", hostname());
        Map<String, Object> r = anonymous.post("/teach/pair", req);
        if (!"PAIRED".equals(r.get("status"))) {
            out.put("status", "REFUSED");
            out.put("reason", String.valueOf(r.get("reason")));
            log.warn("pair: refused by Cornerman: " + r.get("reason"));
            return out;
        }
        String deviceId = String.valueOf(r.get("deviceId"));
        if (!lib.device().deviceId().equals(deviceId)) {
            out.put("status", "REFUSED");
            out.put("reason", "DEVICE_ID_MISMATCH");
            log.error("pair: Cornerman's device id " + deviceId + " is not this device's " + lib.device().deviceId() + "; nothing written");
            return out;
        }
        String token = String.valueOf(r.get("token"));
        if (!token.matches("[0-9a-f]{64}")) {
            out.put("status", "REFUSED");
            out.put("reason", "BAD_TOKEN");
            return out;
        }
        Map<String, Object> p = new LinkedHashMap<>();
        p.put("endpoint", endpoint.replaceAll("/+$", ""));
        p.put("token", token);
        p.put("deviceId", deviceId);
        p.put("profile", String.valueOf(r.get("profile")));
        p.put("pairedAt", Instant.now().toString());
        Path f = base.resolve("pairing.json");
        Path tmp = base.resolve("pairing.json.tmp");
        Files.deleteIfExists(tmp);
        Files.createFile(tmp);
        TeachLog.ownerOnly(tmp);
        Files.writeString(tmp, Json.write(p), StandardCharsets.UTF_8);
        Files.move(tmp, f, StandardCopyOption.REPLACE_EXISTING, StandardCopyOption.ATOMIC_MOVE);
        log.info("pair: paired as device " + deviceId + ", profile " + p.get("profile") + "; token kept in pairing.json (owner only)");
        out.put("status", "PAIRED");
        out.put("deviceId", deviceId);
        out.put("profile", p.get("profile"));
        return out;
    }

    static String hostname() {
        try {
            return InetAddress.getLocalHost().getHostName();
        } catch (IOException e) {
            return "device";
        }
    }
}
