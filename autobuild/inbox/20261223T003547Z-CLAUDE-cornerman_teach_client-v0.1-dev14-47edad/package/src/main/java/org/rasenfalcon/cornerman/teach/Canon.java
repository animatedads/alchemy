/* Cornerman Teach client. Architecture: Tom Dyer. Coding: Claude (Opus 5.5), 19 Dec 2026. */
package org.rasenfalcon.cornerman.teach;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.util.ArrayList;
import java.util.HexFormat;
import java.util.List;
import java.util.Map;
import java.util.TreeMap;

/**
 * Canonical form for hashing and signing lesson versions: keys sorted at every level, strings,
 * whole numbers, booleans, lists and maps only (the same rule Cornerman Record uses), then SHA-256.
 */
public final class Canon {
    private Canon() {}

    public static Object canonical(Object v) {
        if (v instanceof Map<?, ?> m) {
            TreeMap<String, Object> t = new TreeMap<>();
            for (Map.Entry<?, ?> e : m.entrySet()) t.put(String.valueOf(e.getKey()), canonical(e.getValue()));
            return t;
        }
        if (v instanceof List<?> l) {
            List<Object> out = new ArrayList<>();
            for (Object o : l) out.add(canonical(o));
            return out;
        }
        if (v instanceof Double d) {
            if (d == Math.rint(d) && !Double.isInfinite(d)) return d.longValue();
            throw new IllegalArgumentException("fractions are not allowed in a lesson: " + d);
        }
        if (v instanceof Integer i) return i.longValue();
        return v;
    }

    public static byte[] bytes(Object v) {
        return Json.write(canonical(v)).getBytes(StandardCharsets.UTF_8);
    }

    public static String sha256(Object v) {
        return sha256(bytes(v));
    }

    public static String sha256(byte[] b) {
        try {
            return HexFormat.of().formatHex(MessageDigest.getInstance("SHA-256").digest(b));
        } catch (Exception e) {
            throw new IllegalStateException(e);
        }
    }
}
