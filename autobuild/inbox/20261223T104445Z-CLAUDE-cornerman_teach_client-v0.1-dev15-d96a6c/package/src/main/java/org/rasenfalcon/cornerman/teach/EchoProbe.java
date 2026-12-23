/* Cornerman Teach client. Architecture: Tom Dyer. Coding: Claude (Opus 5.5), 19 Dec 2026. */
package org.rasenfalcon.cornerman.teach;

import com.sun.jna.Library;
import com.sun.jna.Native;

/**
 * Is the terminal echoing? A program asking for a password (sudo, ssh, read -s) turns echo off;
 * while it is off the microphone is muted (TT24). Linux only: the line settings live on the pty's
 * slave side (the master has its own, always raw), so the probe opens the slave read-only without
 * making it a controlling terminal, and reads c_lflag (the fourth 32-bit word); ECHO is 0x8, ICANON 0x2.
 * OFF means a password prompt: echo off in line mode. Readline at the prompt and full-screen programs
 * turn both off, which is ON here (not a secret prompt).
 * Elsewhere (Windows ConPTY has no such flag) it answers UNKNOWN, and the caller keeps the mic as is.
 */
public final class EchoProbe {
    public enum State { ON, OFF, UNKNOWN }

    interface C extends Library {
        int tcgetattr(int fd, byte[] termios);

        int open(String path, int flags);

        int close(int fd);
    }

    private static final C LIBC = load();

    private static C load() {
        try {
            String os = System.getProperty("os.name", "").toLowerCase(java.util.Locale.ROOT);
            return os.contains("linux") ? Native.load("c", C.class) : null;
        } catch (Throwable t) {
            return null;
        }
    }

    private EchoProbe() {}

    public static State echo(int slaveFd) {
        if (LIBC == null || slaveFd < 0) return State.UNKNOWN;
        byte[] t = new byte[64];
        if (LIBC.tcgetattr(slaveFd, t) != 0) return State.UNKNOWN;
        int lflag = (t[12] & 0xff) | (t[13] & 0xff) << 8 | (t[14] & 0xff) << 16 | (t[15] & 0xff) << 24;
        // A shell's line editor (readline) switches both ECHO and ICANON off while you type at the prompt,
        // and full-screen programs do the same. A password prompt turns ECHO off but keeps line mode.
        boolean echo = (lflag & 0x8) != 0;
        boolean canonical = (lflag & 0x2) != 0;
        return !echo && canonical ? State.OFF : State.ON;
    }

    static final int O_RDONLY_NOCTTY_NONBLOCK = 0x100 | 0x800;

    /** Opens the slave side of a pty4j process's terminal for probing, or -1. The caller closes it with release. */
    public static int slaveFd(com.pty4j.PtyProcess p) {
        if (LIBC == null || !(p instanceof com.pty4j.unix.UnixPtyProcess u)) return -1;
        String name = u.getPty().getSlaveName();
        if (name == null || !name.startsWith("/dev/")) return -1;
        return LIBC.open(name, O_RDONLY_NOCTTY_NONBLOCK);
    }

    public static void release(int fd) {
        if (LIBC != null && fd >= 0) LIBC.close(fd);
    }
}
