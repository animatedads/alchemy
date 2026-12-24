/* Cornerman Teach client. Architecture: Tom Dyer. Coding: Claude (Opus 5.5), 19 Dec 2026. */
package org.rasenfalcon.cornerman.teach;

import java.io.IOException;
import java.io.InputStream;
import java.nio.file.Path;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * Cornerman Teach client, v0.1-dev6.
 *   teach terminal          start Teach Terminal (local page with a shell) and open it in the default browser
 *   teach browse [url]      open the teach window (own profile) at url
 *   teach mcp               serve the approved lessons to an MCP agent on this computer, over stdio (dev15)
 *   teach signin URL        sign in to your Cornerman in your own browser (dev16); signout, account
 *   teach bridge            pass an MCP agent on this computer on to your Cornerman, over stdio (dev16)
 *   teach version
 * Captures go to ~/.cornerman-teach/outbox for review; the running log to ~/.cornerman-teach/teach.log.
 */
public final class Main {
    public static final String VERSION = "0.1-dev19";

    private Main() {}

    public static void main(String[] args) throws Exception {
        String cmd = args.length == 0 ? "help" : args[0];
        Path base = Path.of(System.getProperty("user.home"), ".cornerman-teach");
        TeachLog log = new TeachLog(base.resolve("teach.log"), System.err, "cornerman-teach");
        switch (cmd) {
            case "version" -> System.out.println("cornerman_teach_client " + VERSION);
            case "terminal", "browse", "library", "sync", "pair", "mcp", "signin", "signout", "account", "bridge" -> {
                try {
                    Privilege.refuseElevated();
                } catch (IllegalStateException e) {
                    log.error(e.getMessage());
                    System.exit(2);
                }
                java.io.PrintStream out = System.out;
                if (cmd.equals("mcp") || cmd.equals("bridge")) System.setOut(System.err); // stdout belongs to the protocol (LM02)
                Library lib = new Library(base, log);
                switch (cmd) {
                    case "terminal" -> terminal(log, lib);
                    case "browse" -> browse(log, lib, args.length > 1 ? args[1] : "about:blank");
                    case "library" -> library(log, lib, base);
                    case "mcp" -> new LocalMcp(lib, log).serve(System.in, out);
                    case "bridge" -> {
                        java.util.Set<String> only = java.util.Set.of();
                        int calls = 0;
                        for (int i = 1; i < args.length; i++) {
                            if (args[i].equals("--only") && i + 1 < args.length && args[i + 1].matches("[a-z][a-z0-9_.]*(,[a-z][a-z0-9_.]*)*")) only = java.util.Set.of(args[++i].split(","));
                            else if (args[i].equals("--calls") && i + 1 < args.length && args[i + 1].matches("[1-9][0-9]{0,5}")) calls = Integer.parseInt(args[++i]);
                            else { // a limit that is not understood must not become no limit
                                System.err.println("usage: teach bridge [--only TOOL,TOOL] [--calls N]");
                                System.exit(2);
                            }
                        }
                        new Bridge(new Account(base, lib.crypto(), log), log, only, calls).serve(System.in, out);
                    }
                    case "signin", "signout", "account" -> System.exit(account(new Account(base, lib.crypto(), log), args));
                    case "pair" -> {
                        if (args.length != 3) {
                            System.out.println("usage: teach pair https://your-cornerman CODE   (the code is on your signed-in Cornerman page)");
                            System.exit(2);
                        }
                        String endpoint = args[1].replaceAll("/+$", "");
                        System.out.println(Json.write(PairClient.pair(lib, base, endpoint, args[2], SyncClient.https(endpoint, null), log)));
                    }
                    default -> System.out.println(Json.write(new SyncClient(lib, log, SyncClient.pairedTransport(base)).syncOnce()));
                }
            }
            default -> System.out.println("usage: teach terminal | teach browse [url] | teach library | teach pair ENDPOINT CODE | teach sync | teach mcp | teach signin URL [--ca FILE] [--no-browser] | teach account | teach signout | teach bridge [--only TOOL,TOOL] [--calls N] | teach version");
        }
    }

    /** dev16: one line of JSON for each thing that happens, so that a program can follow it. Never a token. */
    private static int account(Account account, String[] args) throws IOException {
        Map<String, Object> said = new LinkedHashMap<>();
        try {
            if (args[0].equals("account")) {
                said.putAll(account.describe());
            } else if (args[0].equals("signout")) {
                Account.Out out = account.signOut();
                said.put("status", out.held() ? "SIGNED_OUT" : "NOT_SIGNED_IN");
                if (!out.held()) said.put("says", "This computer held no sign-in.");
                else {
                    boolean ended = out.code().isEmpty();
                    said.put("atCornerman", ended ? "ENDED" : "NOT_ENDED");
                    if (!ended) said.put("code", out.code());
                    said.put("says", ended ? "Signed out. The access of this computer has ended at Cornerman too."
                        : "Signed out on this computer. " + switch (out.code()) {
                            case "TOO_OLD" -> "This Cornerman cannot end the access from here yet. It ends by itself after 30 days without use.";
                            case "UNREADABLE" -> "The sign-in could not be read, so Cornerman could not be told.";
                            default -> "Cornerman could not be told.";
                        } + (out.code().equals("TOO_OLD") || out.site().isEmpty() ? "" : " End the access yourself on its page " + out.site() + "/connected."));
                }
            } else {
                String url = null;
                Path ca = null;
                boolean open = true;
                for (int i = 1; i < args.length; i++) {
                    if (args[i].equals("--no-browser")) open = false;
                    else if (args[i].equals("--ca") && i + 1 < args.length) ca = Path.of(args[++i]);
                    else if (url == null && !args[i].startsWith("--")) url = args[i];
                    else throw new Account.Trouble("USAGE", "usage: teach signin https://your-cornerman [--ca FILE] [--no-browser]");
                }
                Map<String, Object> now = account.load();
                if (url == null && now != null) url = String.valueOf(now.get("endpoint"));
                if (url == null) throw new Account.Trouble("USAGE", "usage: teach signin https://your-cornerman [--ca FILE] [--no-browser]");
                boolean browser = open;
                said.putAll(account.signIn(url, ca, java.time.Duration.ofMinutes(10), address -> {
                    System.out.println(Json.write(new LinkedHashMap<>(Map.of("status", "OPEN", "address", address))));
                    System.out.flush();
                    if (!browser) return;
                    try {
                        if (java.awt.Desktop.isDesktopSupported()) java.awt.Desktop.getDesktop().browse(java.net.URI.create(address));
                    } catch (Exception | Error e) {
                        System.err.println("could not open a browser automatically; open the address above");
                    }
                }));
            }
        } catch (Account.Trouble e) {
            said.put("status", "FAILED");
            said.put("code", e.code);
            said.put("says", e.getMessage());
        }
        System.out.println(Json.write(said));
        return "FAILED".equals(said.get("status")) ? 1 : 0;
    }

    static Map<String, byte[]> webPages() throws IOException {
        Map<String, byte[]> m = new LinkedHashMap<>();
        load(m, List.of("index.html", "xterm.js", "xterm.css", "teach.css", "teach-terminal.js"));
        load(m, SHARED);
        return m;
    }

    static Map<String, byte[]> libraryPages() throws IOException {
        Map<String, byte[]> m = new LinkedHashMap<>();
        load(m, List.of("library.html", "library.css", "library.js"));
        load(m, SHARED);
        m.put("/index.html", m.get("/library.html"));
        return m;
    }

    /** Shared by both pages (dev8): the tokens and controls, and the bundled fonts (SIL OFL 1.1, licences in /web/fonts). */
    static final List<String> SHARED = List.of("cm.css", "fonts/ahnext-latin.woff2", "fonts/ahnext-latin-ext.woff2",
        "fonts/ahmono-latin.woff2", "fonts/ahmono-latin-ext.woff2");

    private static void load(Map<String, byte[]> m, List<String> files) throws IOException {
        for (String f : files) {
            try (InputStream in = Main.class.getResourceAsStream("/web/" + f)) {
                if (in == null) throw new IOException("missing resource /web/" + f);
                m.put("/" + f, in.readAllBytes());
            }
        }
    }

    static void library(TeachLog log, Library lib, Path base) throws Exception {
        LibrarySession session = new LibrarySession(lib, new SyncClient(lib, log, SyncClient.pairedTransport(base)), log);
        try (LocalServer server = new LocalServer(libraryPages(), session, 30 * 60_000L, log)) {
            String url = server.launchUrl();
            log.info("Library on 127.0.0.1:" + server.port());
            System.out.println("Open this address (it holds your one-time launch key): " + url);
            try {
                if (java.awt.Desktop.isDesktopSupported()) java.awt.Desktop.getDesktop().browse(java.net.URI.create(url));
            } catch (Exception | Error e) {
                log.info("could not open a browser automatically; open the address above");
            }
            server.serveForever();
        }
    }

    static void terminal(TeachLog log, Library lib) throws Exception {
        TerminalSession session = new TerminalSession(log, new Outbox(lib));
        try (LocalServer server = new LocalServer(webPages(), session, 10 * 60_000L, log)) {
            String url = server.launchUrl();
            log.info("Teach Terminal on 127.0.0.1:" + server.port());
            System.out.println("Open this address (it holds your one-time launch key): " + url);
            try {
                if (java.awt.Desktop.isDesktopSupported()) java.awt.Desktop.getDesktop().browse(java.net.URI.create(url));
            } catch (Exception | Error e) {
                log.info("could not open a browser automatically; open the address above");
            }
            server.serveForever();
        }
    }

    static void browse(TeachLog log, Library lib, String url) throws Exception {
        try (TeachWindow w = new TeachWindow(log)) {
            w.useLearned(lib.learned());
            w.open(TeachWindow.profileDir(), url, List.of());
            log.info("teach window open; close it to finish");
            Outbox outbox = new Outbox(lib);
            Runtime.getRuntime().addShutdownHook(new Thread(() -> save(w, outbox, log)));
            while (w.isOpen()) Thread.sleep(500);
            save(w, outbox, log);
        }
    }

    private static boolean saved;

    static synchronized void save(TeachWindow w, Outbox outbox, TeachLog log) {
        if (saved) return;
        saved = true;
        try {
            writeCapture(w, outbox, log);
        } catch (IOException e) {
            log.error("could not write capture: " + e.getMessage());
        }
    }

    /** The teach window's capture: steps and the session's notes. dev14 (WN06): notes alone are kept too. Null: nothing to keep. */
    static Path writeCapture(TeachWindow w, Outbox outbox, TeachLog log) throws IOException {
        List<Map<String, Object>> steps = w.recorder().steps();
        List<Map<String, Object>> notes = w.notes();
        if (steps.isEmpty() && notes.isEmpty()) { log.info("nothing taught; no capture written"); return null; }
        Map<String, Object> extra = new LinkedHashMap<>();
        if (!notes.isEmpty()) extra.put("narration", new java.util.ArrayList<Object>(notes));
        Path f = outbox.write(outbox.capture("BROWSER", steps, extra));
        log.info("capture written: " + f.getFileName() + " steps=" + steps.size() + " notes=" + notes.size());
        return f;
    }
}
