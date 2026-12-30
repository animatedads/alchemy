/*
 * Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.
 * Made available under the Common Public License v1.0.
 * Architecture: Tom Dyer.  Coding: Claude (Fable 5.2).
 */
package com.rasenfalcon.oorexx;

import java.nio.charset.StandardCharsets;
import java.util.concurrent.LinkedBlockingQueue;

/**
 * The ooRexx interpreter inside this app's process.  One program runs at a
 * time, on a thread of its own with a large stack; its SAY, trace and error
 * lines come to the listener, PULL takes the lines given to send(), and
 * ADDRESS ANDROID commands come to the listener too.
 */
public final class RexxHost {
    /** Called on interpreter threads, never on the main thread. */
    public interface Listener {
        void output(String line, boolean trace);
        void ended(String program, int rc);
        /** The program waits for a line; console: it is the console's own prompt. */
        void waiting(boolean console);
        /** An ADDRESS ANDROID command; returns RC (negative: FAILURE). */
        int command(String command, StringBuilder reply);
    }

    private static final Object END = new Object();
    private static final LinkedBlockingQueue<Object> input = new LinkedBlockingQueue<>();
    private static volatile Listener listener;
    private static volatile boolean running;
    private static volatile boolean nextPullIsConsole;
    private static volatile boolean atConsolePrompt;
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

    /** True while the console waits at its own prompt: nothing else runs. */
    public static boolean isAtConsolePrompt() { return running && atConsolePrompt; }

    /** Starts a program; false if one is running already. */
    public static synchronized boolean start(final String program) {
        if (running) {
            return false;
        }
        running = true;
        nextPullIsConsole = false;
        atConsolePrompt = false;
        input.clear();
        // ooRexx recurses deeply: 16 MB of stack, not a thread's default
        Thread thread = new Thread(null, new Runnable() {
            @Override public void run() {
                int rc = -1;
                try {
                    rc = nativeRun(program);
                } finally {
                    running = false;
                    atConsolePrompt = false;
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

    /**
     * Raises HALT in the running program.  False when there is nothing to
     * halt: no program, or only the console waiting at its prompt.
     */
    public static boolean halt() {
        if (!running || atConsolePrompt) {
            return false;
        }
        nativeHalt();
        // a program waiting in PULL is waiting in Java: let it go, with an
        // empty line, so that it meets the HALT
        input.add(END);
        return true;
    }

    // ---- called from native code (orxhost_jni.cpp) ----

    static void onOutput(byte[] text, boolean trace) {
        Listener l = listener;
        if (l != null) {
            l.output(new String(text, StandardCharsets.UTF_8), trace);
        }
    }

    static byte[] onInput() {
        boolean console = nextPullIsConsole;
        nextPullIsConsole = false;
        if (console) {
            // a Halt that found nothing waiting left its marker: not the console's
            while (input.peek() == END) {
                input.poll();
            }
        }
        atConsolePrompt = console;
        Listener l = listener;
        if (l != null) {
            l.waiting(console);
        }
        try {
            Object line = input.take();
            return line == END ? null : ((String) line).getBytes(StandardCharsets.UTF_8);
        } catch (InterruptedException e) {
            return null;
        } finally {
            atConsolePrompt = false;
        }
    }

    /** Answers "rc" + line end + reply. */
    static byte[] onCommand(byte[] text) {
        String command = new String(text, StandardCharsets.UTF_8).trim();
        int rc;
        StringBuilder reply = new StringBuilder();
        if (command.equals("prompt console")) {
            // console.rex says its next PULL is its own prompt
            nextPullIsConsole = true;
            rc = 0;
        } else {
            Listener l = listener;
            rc = l == null ? -1 : l.command(command, reply);
        }
        return (rc + "\n" + reply).getBytes(StandardCharsets.UTF_8);
    }
}
