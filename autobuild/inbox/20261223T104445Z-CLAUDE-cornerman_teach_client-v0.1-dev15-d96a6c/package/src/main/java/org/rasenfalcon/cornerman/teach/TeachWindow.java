/* Cornerman Teach client. Architecture: Tom Dyer. Coding: Claude (Opus 5.5), 19 Dec 2026. */
package org.rasenfalcon.cornerman.teach;

import java.io.IOException;
import java.io.InputStream;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;

/**
 * The teach window (decision C2): a Chromium-family browser with its own teaching profile,
 * driven over the DevTools protocol. The Teach panel goes into every page in an isolated world;
 * its events arrive on a binding that only that world can call.
 *
 * Never the person's main profile (TT10): a debugging port on it would expose every cookie to any
 * local process. Declares itself in the user agent, as browser-ui-kit does.
 */
public final class TeachWindow implements AutoCloseable {
    public static final String WORLD = "cornermanTeach";
    public static final String UA_SUFFIX = " CornermanTeach/0.1 (user-teaching; +https://rasenfalcon.com)";

    private final TeachLog log;
    private final BrowserRecorder recorder = new BrowserRecorder();
    private final Map<String, Long> worldContext = new ConcurrentHashMap<>();
    private final List<String> ready = new java.util.concurrent.CopyOnWriteArrayList<>();
    private Process browser;
    private DevTools dt;
    private String panelScript;
    private volatile String userAgent = "";
    private volatile boolean secretFocus;
    private volatile String lastSession;
    private final Map<String, String> pageUrl = new ConcurrentHashMap<>(); // dev15: the address each page is on, in memory only
    private final SpeechHost speech;

    public TeachWindow(TeachLog log) {
        this.log = log;
        this.speech = new SpeechHost(log, new Speech.Listener() {
            public void command(String c) { spoken(c); }

            public void narration(Map<String, Object> n) { addNote(n); }
        }, () -> recorder.steps().size());
        speech.secretFocus(() -> secretFocus);
    }

    public SpeechHost speech() { return speech; }

    // ---------- dev14 (Claude (Fable 5.2); sealed WN01-WN07, REQ-00014113): the session's notes ----------

    /** A note of this session, typed or spoken. The panel is rebuilt on every page, so the list lives here. */
    private record Said(int id, Map<String, Object> note) {}
    private final List<Said> said = new ArrayList<>();
    private int nextNote = 1;
    private volatile Learned learned = new Learned();
    private volatile boolean speechOn;
    private final String home = System.getProperty("user.home");

    /** Words learned from corrections (dev13); without this call they are kept for this run only. */
    void useLearned(Learned l) { learned = l; }

    private void addNote(Map<String, Object> n) {
        synchronized (said) { said.add(new Said(nextNote++, n)); }
        pushNotes();
    }

    /** A note typed in the panel (WN01). The page never sees it. */
    void typedNote(String text) {
        if (text == null || text.isBlank()) return;
        Map<String, Object> n = Notes.typed(text, home);
        n.put("afterStep", recorder.steps().size());
        addNote(n);
        log.info("typed note added");
    }

    /** Tests: a note as the speech model gave it. In the teach window nothing in it is changed (WN02). */
    void heardForTests(String text) {
        Map<String, Object> n = new LinkedHashMap<>();
        n.put("kind", "NARRATION");
        n.put("afterStep", recorder.steps().size());
        n.put("text", text);
        n.put("class", "NOTE");
        n.put("taughtBy", "stated-by-user (spoken)");
        addNote(n);
    }

    /** Corrects a note, learning from a spoken one (WN03); blank text removes it. */
    void editNote(int id, String text) {
        synchronized (said) {
            for (Said s : said) {
                if (s.id() != id) continue;
                if (text == null || text.isBlank()) { said.remove(s); break; }
                try {
                    int k = Notes.learn(s.note(), text, home, learned);
                    if (k > 0) log.info("learned " + k + " phrase(s) from a correction");
                } catch (java.io.IOException e) {
                    log.warn("learned words not saved: " + e.getMessage());
                }
                Notes.edit(s.note(), text, home);
                break;
            }
        }
        pushNotes();
    }

    /** The notes as they are saved, in the order they were made. */
    public List<Map<String, Object>> notes() {
        List<Map<String, Object>> out = new ArrayList<>();
        synchronized (said) { for (Said s : said) out.add(new LinkedHashMap<>(s.note())); }
        return out;
    }

    /** What the panel lists: the words, and a reading to offer; nothing else of the note. */
    List<Object> shownNotes() {
        List<Object> out = new ArrayList<>();
        synchronized (said) {
            for (Said s : said) {
                Map<String, Object> n = s.note();
                Map<String, Object> v = new LinkedHashMap<>();
                v.put("id", s.id());
                v.put("text", n.get("text"));
                v.put("spoken", !Notes.TYPED.equals(n.get("taughtBy")));
                String maybe = Notes.maybe(n, learned, false);
                if (!maybe.isEmpty()) v.put("maybe", maybe);
                out.add(v);
            }
        }
        return out;
    }

    private void pushNotes() { inPanel("window.__cmNotes && window.__cmNotes(" + Json.write(shownNotes()) + ")"); }

    /** Tests: as if Speech had been switched on in the panel (no microphone on the test host). */
    void speechOnForTests(boolean on) { speechOn = on; }

    /** True while a password, one-time-code or card field has focus in the teach window (TT24). */
    public boolean secretFieldFocused() { return secretFocus; }

    /** For the headless test harness: a headless page never has window focus, so focus events need emulation. */
    void emulateFocusForTests() throws Exception {
        for (String sid : ready) dt.call(sid, "Emulation.setFocusEmulationEnabled", DevTools.params("enabled", true));
    }

    /** For the test harness: acts as if a spoken command had been recognised. */
    void spokenForTests(String c) { spoken(c); }

    /** A spoken command (TT27): teaching on or off, or a mark on the selection or focused element. */
    private void spoken(String c) {
        switch (c) {
            case "start teaching", "stop teaching" -> {
                boolean on = c.startsWith("start");
                recorder.setTeaching(on);
                String s = lastSession != null ? lastSession : ready.isEmpty() ? null : ready.get(0);
                if (on && s != null) recorder.startedOn(pageUrl.get(s)); // dev15 (WA01)
                inPanel("window.__cmTeachState(" + on + ")");
            }
            case "interested in this" -> inPanel("window.__cmSpokenMark('INTEREST')");
            case "check this" -> inPanel("window.__cmSpokenMark('CHECK')");
            case "summarise this" -> inPanel("window.__cmSpokenMark('SUMMARY')");
            case "never do this here" -> inPanel("window.__cmSpokenMark('AVOID')");
            default -> { /* mute and this is secret are handled by Speech */ }
        }
        inPanel("window.__cmHeard(" + Json.write("Command: " + c) + ")");
    }

    private void inPanel(String expression) {
        String s = lastSession != null ? lastSession : ready.isEmpty() ? null : ready.get(0);
        Long ctx = s == null ? null : worldContext.get(s);
        if (ctx == null) return;
        new Thread(() -> {
            try { dt.call(s, "Runtime.evaluate", DevTools.params("expression", expression, "contextId", ctx)); } catch (Exception ignored) { /* page gone */ }
        }, "teach-panel-call").start();
    }

    /** Panel controls that belong to the client, not to the capture. Returns true if handled. */
    private boolean control(Map<String, Object> e) {
        switch (String.valueOf(e.get("t"))) {
            case "focus" -> { secretFocus = Boolean.TRUE.equals(e.get("secret")); return true; }
            case "ptt" -> { speech.ptt(Boolean.TRUE.equals(e.get("down"))); return true; }
            case "speech" -> {
                boolean on = Boolean.TRUE.equals(e.get("on"));
                speechOn = on && speech.enable(true, false);
                if (!on) speech.enable(false, false);
                if (on && !speechOn) {
                    inPanel("window.__cmSpeechState(false); window.__cmHeard(" + Json.write(String.valueOf(speech.unavailable())) + ")");
                }
                return true;
            }
            case "note" -> { typedNote(e.get("text") == null ? "" : String.valueOf(e.get("text"))); return true; }
            case "noteEdit" -> {
                int id = e.get("id") instanceof Number n ? n.intValue() : -1;
                editNote(id, e.get("text") == null ? "" : String.valueOf(e.get("text")));
                return true;
            }
            default -> { return false; }
        }
    }

    public BrowserRecorder recorder() { return recorder; }

    public boolean isOpen() { return browser != null && browser.isAlive(); }

    public static Path profileDir() {
        return Path.of(System.getProperty("user.home"), ".cornerman-teach", "browser-profile");
    }

    /** The default profile folders of Chrome, Chromium and Edge on this OS. */
    public static List<Path> defaultProfiles() {
        String home = System.getProperty("user.home");
        List<Path> l = new ArrayList<>();
        if (Privilege.windows()) {
            String lad = System.getenv("LOCALAPPDATA");
            if (lad != null) {
                l.add(Path.of(lad, "Google", "Chrome", "User Data"));
                l.add(Path.of(lad, "Microsoft", "Edge", "User Data"));
                l.add(Path.of(lad, "Chromium", "User Data"));
            }
        } else if (System.getProperty("os.name", "").toLowerCase(Locale.ROOT).contains("mac")) {
            l.add(Path.of(home, "Library", "Application Support", "Google", "Chrome"));
            l.add(Path.of(home, "Library", "Application Support", "Microsoft Edge"));
            l.add(Path.of(home, "Library", "Application Support", "Chromium"));
        } else {
            l.add(Path.of(home, ".config", "google-chrome"));
            l.add(Path.of(home, ".config", "chromium"));
            l.add(Path.of(home, ".config", "microsoft-edge"));
            l.add(Path.of(home, ".config", "google-chrome-beta"));
        }
        return l;
    }

    /** TT10: refuses a profile that is, or is inside, a browser's default profile folder. */
    public static void checkProfile(Path dir) {
        Path d = dir.toAbsolutePath().normalize();
        for (Path p : defaultProfiles()) {
            Path n = p.toAbsolutePath().normalize();
            if (d.equals(n) || d.startsWith(n)) {
                throw new IllegalArgumentException("refused: " + d + " is a browser's default profile; "
                    + "the teach window uses its own profile only");
            }
        }
    }

    /** Program names of Chromium-family browsers, searched on PATH. */
    static final List<String> NAMES = List.of("google-chrome", "google-chrome-stable", "chromium", "chromium-browser",
        "microsoft-edge", "microsoft-edge-stable", "brave-browser", "chrome", "msedge");

    /** Flatpak app ids of Chromium-family browsers, in order of preference. */
    static final List<String> FLATPAKS = List.of("com.google.Chrome", "com.microsoft.Edge", "org.chromium.Chromium", "com.brave.Browser");

    /** The program that starts the browser, as found (kept for messages and the test script). */
    public static String findBrowser() {
        return String.join(" ", browserCommand(Path.of("<profile>")));
    }

    /**
     * The command that starts the browser with this teaching profile. CORNERMAN_TEACH_BROWSER may name a
     * program or "flatpak:APP.ID". A Flatpak browser is run with access granted to the teaching profile
     * folder only (flatpak run --filesystem=PROFILE), so it can write its DevTools port file there.
     */
    public static List<String> browserCommand(Path profile) {
        String env = System.getenv("CORNERMAN_TEACH_BROWSER");
        if (env != null && !env.isBlank()) {
            if (env.startsWith("flatpak:")) return flatpak(env.substring(8), profile);
            return List.of(env);
        }
        List<String> c = new ArrayList<>();
        if (Privilege.windows()) {
            for (String base : new String[] {System.getenv("ProgramFiles"), System.getenv("ProgramFiles(x86)"), System.getenv("LOCALAPPDATA")}) {
                if (base == null) continue;
                c.add(base + "\\Google\\Chrome\\Application\\chrome.exe");
                c.add(base + "\\Microsoft\\Edge\\Application\\msedge.exe");
            }
        } else {
            String path = System.getenv("PATH");
            if (path != null) {
                for (String dirName : path.split(java.io.File.pathSeparator)) {
                    for (String n : NAMES) c.add(dirName + "/" + n);
                }
            }
            c.addAll(List.of("/opt/google/chrome/chrome", "/opt/google/chrome/google-chrome", "/opt/microsoft/msedge/msedge",
                "/usr/lib64/chromium/chromium", "/usr/lib/chromium/chromium", "/usr/lib64/chromium-browser/chromium-browser",
                "/snap/bin/chromium", "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"));
        }
        for (String s : c) if (Files.isExecutable(Path.of(s))) return List.of(s);
        String app = installedFlatpak(System.getProperty("user.home"));
        if (app != null) return flatpak(app, profile);
        throw new IllegalStateException("no Chrome, Edge or Chromium found on PATH (" + String.join(", ", NAMES)
            + "), in /opt, or as a Flatpak (" + String.join(", ", FLATPAKS) + "); set CORNERMAN_TEACH_BROWSER to a program or flatpak:APP.ID");
    }

    /** The first installed Flatpak browser, system-wide or for this user, if flatpak itself is present. */
    static String installedFlatpak(String home) {
        if (flatpakProgram() == null) return null;
        for (String app : FLATPAKS) {
            if (Files.isDirectory(Path.of("/var/lib/flatpak/app", app)) || Files.isDirectory(Path.of(home, ".local/share/flatpak/app", app))) return app;
        }
        return null;
    }

    static String flatpakProgram() {
        for (String p : List.of("/usr/bin/flatpak", "/usr/local/bin/flatpak", "/bin/flatpak")) if (Files.isExecutable(Path.of(p))) return p;
        return null;
    }

    static List<String> flatpak(String app, Path profile) {
        if (!app.matches("[A-Za-z0-9_.-]+")) throw new IllegalArgumentException("bad Flatpak app id: " + app);
        String fp = flatpakProgram() == null ? "flatpak" : flatpakProgram();
        return List.of(fp, "run", "--branch=stable", "--filesystem=" + profile.toAbsolutePath(), app);
    }

    /**
     * Opens the teach window at {@code url}. {@code extraArgs} exists for the test harness
     * (headless, and no-sandbox when a CI container runs as root); the product passes none.
     */
    public void open(Path profile, String url, List<String> extraArgs) throws Exception {
        checkProfile(profile);
        Files.createDirectories(profile);
        Path portFile = profile.resolve("DevToolsActivePort");
        Files.deleteIfExists(portFile);
        try (InputStream in = TeachWindow.class.getResourceAsStream("/web/teach-panel.js")) {
            panelScript = new String(in.readAllBytes(), StandardCharsets.UTF_8);
        }
        List<String> cmd = new ArrayList<>(browserCommand(profile));
        cmd.addAll(List.of("--user-data-dir=" + profile.toAbsolutePath(),
            "--remote-debugging-port=0", "--no-first-run", "--no-default-browser-check"));
        if (extraArgs != null) cmd.addAll(extraArgs);
        cmd.add("about:blank");
        log.info("starting teach window: " + (cmd.get(0).endsWith("flatpak") ? "flatpak " + cmd.get(4) : Path.of(cmd.get(0)).getFileName().toString()) + " profile " + profile);
        browser = new ProcessBuilder(cmd).redirectErrorStream(true).redirectOutput(ProcessBuilder.Redirect.DISCARD).start();
        long until = System.currentTimeMillis() + (cmd.get(0).endsWith("flatpak") ? 60_000 : 20_000);
        while (!Files.exists(portFile) || Files.readAllLines(portFile).size() < 2) {
            if (System.currentTimeMillis() > until || !browser.isAlive()) throw new IOException("browser did not open its DevTools port");
            Thread.sleep(100);
        }
        List<String> lines = Files.readAllLines(portFile);
        String ws = "ws://127.0.0.1:" + lines.get(0).trim() + lines.get(1).trim();
        dt = DevTools.connect(ws);
        dt.onEvent(this::onEvent);
        userAgent = String.valueOf(dt.call(null, "Browser.getVersion", null).get("userAgent"));
        dt.call(null, "Target.setAutoAttach", DevTools.params("autoAttach", true, "waitForDebuggerOnStart", true, "flatten", true));
        // the first page (about:blank) is attached by auto-attach; once it is set up, load the start page
        boolean flatpakBrowser = cmd.get(0).endsWith("flatpak");
        if (flatpakBrowser) stepSeconds = 45;
        // room for one set-up step to time out and the retry to finish (dev10)
        long wait = System.currentTimeMillis() + (flatpakBrowser ? 120_000 : 45_000);
        while (ready.isEmpty()) {
            if (System.currentTimeMillis() > wait) throw new IOException("no page to teach in");
            Thread.sleep(50);
        }
        dt.call(ready.get(0), "Page.navigate", DevTools.params("url", url));
    }

    /** How long one set-up command may take. A Flatpak browser starts its first renderer slowly. */
    private long stepSeconds = 15;

    private void setUp(String session, boolean resume) { setUp(session, resume, true); }

    private void setUp(String session, boolean resume, boolean mayRetry) {
        // the first try waits a short time only: when a paused page does not answer, it never does
        long limit = mayRetry ? Math.max(5, stepSeconds / 3) : stepSeconds;
        // A new page is paused until runIfWaitingForDebugger. Commands that do not need the page running go
        // first (user agent, binding, panel script for every new document); then the page is released; then
        // the Page and Runtime domains are enabled. Each answer is awaited on its own, and a slow one is named
        // in the log, so a hang is never a black box.
        String step = "";
        try {
            step = "Emulation.setUserAgentOverride";
            await(dt.send(session, step, DevTools.params("userAgent", userAgent + UA_SUFFIX)), step, limit);
            step = "Runtime.addBinding";
            await(dt.send(session, step, DevTools.params("name", "cornermanTeach", "executionContextName", WORLD)), step, limit);
            step = "Page.addScriptToEvaluateOnNewDocument";
            await(dt.send(session, step, DevTools.params("source", panelScript, "worldName", WORLD)), step, limit);
            if (resume) {
                step = "Runtime.runIfWaitingForDebugger";
                await(dt.send(session, step, null), step, limit);
            }
            step = "Page.enable";
            await(dt.send(session, step, null), step, limit);
            step = "Runtime.enable";
            await(dt.send(session, step, null), step, limit);
            ready.add(session);
        } catch (Exception e) {
            if (mayRetry && e instanceof java.util.concurrent.TimeoutException) {
                // dev10: seen three times in headless runs: the first command to a page still paused at start gets
                // no answer. Release the page and set it up again; the start page is loaded only after set-up, so
                // the user agent and the panel script still apply to it.
                log.warn("page set-up: " + step + " did not answer within " + limit + " s; releasing the page and trying once more");
                try { dt.send(session, "Runtime.runIfWaitingForDebugger", null); } catch (Exception ignored) { /* browser gone */ }
                setUp(session, false, false);
                return;
            }
            log.warn("could not prepare a page: " + step + " did not answer within " + stepSeconds + " s (" + e + ")");
            try {
                Map<String, Object> t = dt.call(null, "Target.getTargets", null);
                for (Object o : (List<?>) t.get("targetInfos")) {
                    Map<?, ?> m = (Map<?, ?>) o;
                    log.warn("  target " + m.get("type") + " attached=" + m.get("attached") + " url=" + BrowserRecorder.urlTemplate(String.valueOf(m.get("url"))));
                }
            } catch (Exception ignored) { /* browser gone */ }
        }
    }

    private Map<String, Object> await(java.util.concurrent.CompletableFuture<Map<String, Object>> f, String what, long seconds) throws Exception {
        long t0 = System.currentTimeMillis();
        Map<String, Object> r = f.get(seconds, java.util.concurrent.TimeUnit.SECONDS);
        long ms = System.currentTimeMillis() - t0;
        if (ms > 2000) log.info("page set-up: " + what + " took " + ms + " ms");
        return r;
    }

    @SuppressWarnings("unchecked")
    private void onEvent(String method, Map<String, Object> p) {
        String session = (String) p.get("_sessionId");
        switch (method) {
            case "Target.attachedToTarget" -> {
                Map<String, Object> info = (Map<String, Object>) p.get("targetInfo");
                String sid = String.valueOf(p.get("sessionId"));
                if ("page".equals(info.get("type"))) new Thread(() -> setUp(sid, true), "teach-attach").start();
                else new Thread(() -> { try { dt.call(sid, "Runtime.runIfWaitingForDebugger", null); } catch (Exception ignored) { } }).start();
            }
            case "Runtime.executionContextCreated" -> {
                Map<String, Object> ctx = (Map<String, Object>) p.get("context");
                if (WORLD.equals(ctx.get("name")) && session != null) {
                    long id = ((Number) ctx.get("id")).longValue();
                    worldContext.put(session, id);
                    boolean on = recorder.teaching();
                    // dev14: a new page gets the whole state: teaching, Speech as it was (WN07) and the notes (WN04)
                    String state = "window.__cmTeachState && (window.__cmTeachState(" + on + "), window.__cmSpeechState(" + speechOn
                        + "), window.__cmNotes(" + Json.write(shownNotes()) + "), 1)";
                    new Thread(() -> {
                        try {
                            dt.call(session, "Runtime.evaluate", DevTools.params("expression", state, "contextId", id));
                        } catch (Exception ignored) { /* page went away */ }
                    }, "teach-state").start();
                }
            }
            case "Page.frameNavigated" -> {
                Map<String, Object> frame = (Map<String, Object>) p.get("frame");
                if (frame != null && frame.get("parentId") == null && session != null) pageUrl.put(session, String.valueOf(frame.get("url")));
                if (frame != null && frame.get("parentId") == null) recorder.navigated(String.valueOf(frame.get("url")));
            }
            case "Runtime.bindingCalled" -> {
                if (!"cornermanTeach".equals(p.get("name"))) return;
                Long expected = session == null ? null : worldContext.get(session);
                Object ctx = p.get("executionContextId");
                if (expected == null || !(ctx instanceof Number n) || n.longValue() != expected) {
                    log.warn("ignored a binding call from outside the Teach world");
                    return;
                }
                lastSession = session;
                try {
                    Object e = Json.parse(String.valueOf(p.get("payload")));
                    if (e instanceof Map<?, ?> m && !control((Map<String, Object>) m)) recorder.event((Map<String, Object>) m);
                } catch (RuntimeException ex) {
                    log.warn("bad event from Teach panel");
                }
            }
            default -> { /* not needed */ }
        }
    }

    /** For the test harness: evaluates JavaScript in the page's main world of the first page. */
    public Object evalInPage(String expression) throws Exception {
        String session = worldContext.keySet().stream().findFirst().orElseThrow();
        Map<String, Object> r = dt.call(session, "Runtime.evaluate", DevTools.params("expression", expression, "returnByValue", true, "awaitPromise", true));
        return ((Map<?, ?>) r.get("result")).get("value");
    }

    /** For the test harness: evaluates JavaScript in the Teach world of the first page. */
    public Object evalInTeachWorld(String expression) throws Exception {
        Map.Entry<String, Long> e = worldContext.entrySet().stream().findFirst().orElseThrow();
        Map<String, Object> r = dt.call(e.getKey(), "Runtime.evaluate", DevTools.params("expression", expression, "returnByValue", true, "contextId", e.getValue()));
        return ((Map<?, ?>) r.get("result")).get("value");
    }

    /** For the test harness and support: a PNG of the first page. */
    public byte[] screenshot() throws Exception {
        Map<String, Object> r = dt.call(ready.get(0), "Page.captureScreenshot", DevTools.params("format", "png"));
        return java.util.Base64.getDecoder().decode(String.valueOf(r.get("data")));
    }

    /** For the test harness: types into the focused element as keystrokes would, Enter for "\r". */
    public void typeKeys(String text) throws Exception {
        for (String part : text.split("(?<=\r)|(?=\r)")) {
            if (part.equals("\r")) {
                dt.call(ready.get(0), "Input.dispatchKeyEvent", DevTools.params("type", "keyDown", "key", "Enter", "code", "Enter",
                    "windowsVirtualKeyCode", 13, "text", "\r"));
                dt.call(ready.get(0), "Input.dispatchKeyEvent", DevTools.params("type", "keyUp", "key", "Enter", "code", "Enter", "windowsVirtualKeyCode", 13));
            } else if (!part.isEmpty()) {
                dt.call(ready.get(0), "Input.insertText", DevTools.params("text", part));
            }
        }
    }

    /** For the test harness (DT01): threads x each commands sent at the same moment; how many were answered within the wait. */
    int burstForTests(int threads, int each, long waitMs) throws Exception {
        Map.Entry<String, Long> e = worldContext.entrySet().stream().findFirst().orElseThrow();
        List<java.util.concurrent.CompletableFuture<Map<String, Object>>> all = java.util.Collections.synchronizedList(new ArrayList<>());
        java.util.concurrent.CountDownLatch go = new java.util.concurrent.CountDownLatch(1);
        List<Thread> senders = new ArrayList<>();
        for (int t = 0; t < threads; t++) {
            Thread th = new Thread(() -> {
                try { go.await(); } catch (InterruptedException ex) { return; }
                for (int k = 0; k < each; k++) {
                    all.add(dt.send(e.getKey(), "Runtime.evaluate", DevTools.params("expression", "1", "returnByValue", true, "contextId", e.getValue())));
                }
            }, "teach-burst");
            senders.add(th);
            th.start();
        }
        go.countDown();
        for (Thread th : senders) th.join(waitMs);
        long until = System.currentTimeMillis() + waitMs;
        int ok = 0;
        for (var f : new ArrayList<>(all)) {
            try { f.get(Math.max(1, until - System.currentTimeMillis()), java.util.concurrent.TimeUnit.MILLISECONDS); ok++; } catch (Exception ignored) { /* lost */ }
        }
        return ok;
    }

    /** For the test harness: real key events, one per character, as a keyboard gives them. */
    public void typeChars(String text) throws Exception {
        for (char c : text.toCharArray()) {
            String k = String.valueOf(c);
            dt.call(ready.get(0), "Input.dispatchKeyEvent", DevTools.params("type", "keyDown", "key", k, "text", k, "unmodifiedText", k));
            dt.call(ready.get(0), "Input.dispatchKeyEvent", DevTools.params("type", "keyUp", "key", k));
        }
    }

    public void navigate(String url) throws Exception {
        dt.call(ready.get(0), "Page.navigate", DevTools.params("url", url));
    }

    @Override
    public void close() {
        speech.close();
        if (dt != null) {
            try { dt.call(null, "Browser.close", null); } catch (Exception ignored) { /* already closing */ }
            dt.close();
        }
        if (browser != null) browser.destroy();
    }
}
