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
        /** JavaScript for the web view: "+" and its value, or "-" and why not. */
        String webEval(String script);
        /** .Android's operations: "+" and the answers, or "-" and why not. */
        String androidBatch(String batch);
    }

    private static final Object END = new Object();
    private static final LinkedBlockingQueue<Object> input = new LinkedBlockingQueue<>();
    // event records of the web view's page (ooDialog), for the program to take
    private static final LinkedBlockingQueue<String> webEvents = new LinkedBlockingQueue<>();
    // event records of native views (.Android)
    private static final LinkedBlockingQueue<String> nativeEvents = new LinkedBlockingQueue<>();
    private static volatile Listener listener;
    private static volatile boolean running;
    private static volatile boolean nextPullIsConsole;
    private static volatile boolean atConsolePrompt;
    private static boolean loaded;
    private static volatile boolean prepared;      // the interpreter can run a program
    private static volatile String current = "";   // the program that runs, or ran last
    private static volatile boolean prompted;      // it has reached the console's prompt once

    private RexxHost() { }

    private static native String nativePrepare(String filesDir);
    private static native int nativeRun(String program, String directory, String argument);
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
            String problem = nativePrepare(filesDir);
            prepared = problem.isEmpty();
            return problem;
        } catch (Throwable t) {
            return String.valueOf(t);
        }
    }

    public static void setListener(Listener l) { listener = l; }

    public static boolean isRunning() { return running; }

    public static boolean isPrepared() { return prepared; }

    /** True while PROGRAM has been started and has not reached the console's prompt yet. */
    public static boolean isStarting(String program) { return running && !prompted && program.equals(current); }

    /** True while the console waits at its own prompt: nothing else runs. */
    public static boolean isAtConsolePrompt() { return running && atConsolePrompt; }

    /** Starts a program from the interpreter's home; false if one is running already. */
    public static boolean start(String program) {
        return start(program, "", "");
    }

    /**
     * Starts a program as the main program, with directory ("" for the home)
     * current while it runs and argument ("" for none) as its argument
     * string; false if a program is running already.
     */
    public static synchronized boolean start(final String program, final String directory, final String argument) {
        if (running || !prepared) {        // (not prepared: startUp is still at it, and starts what waits)
            return false;
        }
        running = true;
        current = program;
        prompted = false;
        nextPullIsConsole = false;
        atConsolePrompt = false;
        input.clear();
        webEvents.clear();
        nativeEvents.clear();
        // ooRexx recurses deeply: 16 MB of stack, not a thread's default
        Thread thread = new Thread(null, new Runnable() {
            @Override public void run() {
                int rc = -1;
                try {
                    rc = nativeRun(program, directory, argument);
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

    /** An event record of the page; called by the web view, on its own thread. */
    public static void postWebEvent(String record) {
        if (running) {
            webEvents.add(record);
        }
    }

    /** An event record of a native view; called on the main thread. */
    public static void postNativeEvent(String record) {
        if (running) {
            nativeEvents.add(record);
        }
    }

    // ---- called from native code (orxhost_jni.cpp) ----

    static byte[] onAndroidBatch(byte[] batch) {
        Listener l = listener;
        String answer = l == null ? "-no screen" : l.androidBatch(new String(batch, StandardCharsets.UTF_8));
        return answer.getBytes(StandardCharsets.UTF_8);
    }

    static byte[] onAndroidNext(int ms) {
        try {
            String record = ms <= 0 ? nativeEvents.poll() : nativeEvents.poll(ms, java.util.concurrent.TimeUnit.MILLISECONDS);
            return record == null ? null : record.getBytes(StandardCharsets.UTF_8);
        } catch (InterruptedException e) {
            return null;
        }
    }

    static byte[] onWebEval(byte[] script) {
        Listener l = listener;
        String answer = l == null ? "-no screen" : l.webEval(new String(script, StandardCharsets.UTF_8));
        return answer.getBytes(StandardCharsets.UTF_8);
    }

    static byte[] onWebNext(int ms) {
        try {
            String record = ms <= 0 ? webEvents.poll() : webEvents.poll(ms, java.util.concurrent.TimeUnit.MILLISECONDS);
            return record == null ? null : record.getBytes(StandardCharsets.UTF_8);
        } catch (InterruptedException e) {
            return null;
        }
    }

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
        if (console) {
            prompted = true;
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
