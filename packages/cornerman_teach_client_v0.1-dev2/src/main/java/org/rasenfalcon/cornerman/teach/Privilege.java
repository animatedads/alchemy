/* Cornerman Teach client. Architecture: Tom Dyer. Coding: Claude (Opus 5.5), 19 Dec 2026. */
package org.rasenfalcon.cornerman.teach;

import java.util.Locale;

/** Teach refuses to run as root or as an elevated Windows Administrator (TT14). */
public final class Privilege {
    private Privilege() {}

    public static boolean windows() {
        return System.getProperty("os.name", "").toLowerCase(Locale.ROOT).startsWith("windows");
    }

    public static boolean isElevated() {
        if (windows()) {
            try {
                return com.sun.jna.platform.win32.Advapi32Util.isCurrentProcessElevated();
            } catch (Throwable t) {
                return true; // cannot tell: refuse, fail safe
            }
        }
        try {
            return new com.sun.security.auth.module.UnixSystem().getUid() == 0;
        } catch (Throwable t) {
            return "root".equals(System.getProperty("user.name"));
        }
    }

    /** Throws if elevated, unless the test harness explicitly asks to check the rule itself. */
    public static void refuseElevated() {
        if (isElevated()) {
            throw new IllegalStateException("Cornerman Teach will not run as root or Administrator: "
                + "a shell behind a web page must have only your own rights");
        }
    }
}
