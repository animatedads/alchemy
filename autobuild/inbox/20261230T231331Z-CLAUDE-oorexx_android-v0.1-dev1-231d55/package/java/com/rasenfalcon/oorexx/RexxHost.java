/*
 * Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.
 * Made available under the Common Public License v1.0.
 * Architecture: Tom Dyer.  Coding: Claude (Fable 5.2).
 */
package com.rasenfalcon.oorexx;

import java.util.concurrent.LinkedBlockingQueue;

/**
 * The ooRexx interpreter inside this app's process.  One program runs at a
 * time, on a thread of its own with a large stack; its SAY, trace and error
 * lines come to the listener, and PULL takes the lines given to send().
 */
public final class RexxHost {
    /** Gets the program's output; called on interpreter threads. */
    public interface Listener {
        void output(String line, boolean trace);
        void ended(String program, int rc);
    }

    private static final Object END = new Object();
    private static final LinkedBlockingQueue<Object> input = new LinkedBlockingQueue<>();
    private static volatile Listener listener;
    private static volatile boolean running;
    private static boolean loaded;

    private RexxHost() { }

    private static native String nativePrepare(String filesDir);
    private static native int nativeRun(String program);
    private static native void nativeHalt();

    /** Loads the native libraries; "" or the reason they cannot be used. */
    public static synchronized String prepare(String filesDir) {
        try {
            if (!loaded) {
                // dependencies first, by name: older Androids do not find a
                // library's own needs inside the APK
                System.loadLibrary("c++_shared");
                System.loadLibrary("rexxapi");
                System.loadLibrary("rexx");
                System.loadLibrary("orxhost");
                loaded = true;
            }
            return nativePrepare(filesDir);
        } catch (Throwable t) {
            return String.valueOf(t);
        }
    }

    public static void setListener(Listener l) { listener = l; }

    public static boolean isRunning() { return running; }

    /** Starts a program; false if one is running already. */
    public static synchronized boolean start(final String program) {
        if (running) {
            return false;
        }
        running = true;
        input.clear();
        // ooRexx recurses deeply: 16 MB of stack, not a thread's default
        Thread thread = new Thread(null, new Runnable() {
            @Override public void run() {
                int rc = -1;
                try {
                    rc = nativeRun(program);
                } finally {
                    running = false;
                    Listener l = listener;
                    if (l != null) {
                        l.ended(program, rc);
                    }
                }
            }
        }, "rexx", 16L * 1024 * 1024);
        thread.start();
        return true;
    }

    /** A line for the program's next PULL. */
    public static void send(String line) { input.add(line); }

    /** Ends the program's input: its next PULL gets an empty line. */
    public static void endInput() { input.add(END); }

    /** Raises HALT in the running program. */
    public static void halt() {
        if (running) {
            nativeHalt();
            input.add(END);
        }
    }

    // ---- called from native code (orxhost_jni.cpp) ----

    static void onOutput(byte[] text, boolean trace) {
        Listener l = listener;
        if (l != null) {
            l.output(new String(text, java.nio.charset.StandardCharsets.UTF_8), trace);
        }
    }

    static byte[] onInput() {
        try {
            Object line = input.take();
            return line == END ? null : ((String) line).getBytes(java.nio.charset.StandardCharsets.UTF_8);
        } catch (InterruptedException e) {
            return null;
        }
    }
}
