/* Cornerman Teach client. Architecture: Tom Dyer. Coding: Claude (Opus 5.5), 19 Dec 2026. */
package org.rasenfalcon.cornerman.teach;

import java.io.IOException;
import java.io.InputStream;
import java.nio.file.Path;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * Cornerman Teach client, v0.1-dev2.
 *   teach terminal          start Teach Terminal (local page with a shell) and open it in the default browser
 *   teach browse [url]      open the teach window (own profile) at url
 *   teach version
 * Captures go to ~/.cornerman-teach/outbox for review; the running log to ~/.cornerman-teach/teach.log.
 */
public final class Main {
    public static final String VERSION = "0.1-dev2";

    private Main() {}

    public static void main(String[] args) throws Exception {
        String cmd = args.length == 0 ? "help" : args[0];
        Path base = Path.of(System.getProperty("user.home"), ".cornerman-teach");
        TeachLog log = new TeachLog(base.resolve("teach.log"), System.err, "cornerman-teach");
        switch (cmd) {
            case "version" -> System.out.println("cornerman_teach_client " + VERSION);
            case "terminal", "browse" -> {
                try {
                    Privilege.refuseElevated();
                } catch (IllegalStateException e) {
                    log.error(e.getMessage());
                    System.exit(2);
                }
                if (cmd.equals("terminal")) terminal(log);
                else browse(log, args.length > 1 ? args[1] : "about:blank");
            }
            default -> System.out.println("usage: teach terminal | teach browse [url] | teach version");
        }
    }

    static Map<String, byte[]> webPages() throws IOException {
        Map<String, byte[]> m = new LinkedHashMap<>();
        for (String f : List.of("index.html", "xterm.js", "xterm.css", "teach.css", "teach-terminal.js")) {
            try (InputStream in = Main.class.getResourceAsStream("/web/" + f)) {
                if (in == null) throw new IOException("missing resource /web/" + f);
                m.put("/" + f, in.readAllBytes());
            }
        }
        return m;
    }

    static void terminal(TeachLog log) throws Exception {
        TerminalSession session = new TerminalSession(log, new Outbox(Outbox.defaultDir()));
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

    static void browse(TeachLog log, String url) throws Exception {
        try (TeachWindow w = new TeachWindow(log)) {
            w.open(TeachWindow.profileDir(), url, List.of());
            log.info("teach window open; close it to finish");
            Outbox outbox = new Outbox(Outbox.defaultDir());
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
            List<Map<String, Object>> steps = w.recorder().steps();
            if (steps.isEmpty()) { log.info("nothing taught; no capture written"); return; }
            Map<String, Object> extra = new LinkedHashMap<>();
            if (!w.speech().notes().isEmpty()) extra.put("narration", new java.util.ArrayList<Object>(w.speech().notes()));
            Path f = outbox.write(outbox.capture("BROWSER", steps, extra));
            log.info("capture written: " + f.getFileName() + " steps=" + steps.size());
        } catch (IOException e) {
            log.error("could not write capture: " + e.getMessage());
        }
    }
}
