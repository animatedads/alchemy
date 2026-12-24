/* Cornerman Teach client. Architecture: Tom Dyer. Coding: Claude (Opus 5.5), 19 Dec 2026. */
package org.rasenfalcon.cornerman.teach;

import com.pty4j.PtyProcess;
import com.pty4j.PtyProcessBuilder;
import com.pty4j.WinSize;

import java.io.IOException;
import java.io.InputStreamReader;
import java.io.OutputStream;
import java.io.Reader;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.attribute.PosixFilePermissions;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * One terminal behind the Teach page: a shell on a pty (pty4j: Unix forkpty, Windows ConPTY),
 * the TerminalRecorder on its output, and the page's messages on the WebSocket.
 *
 * Page to client: {"type":"input","data":..} {"type":"resize","cols":..,"rows":..}
 *   {"type":"teach","on":true|false} {"type":"keepOutput","on":..}
 *   {"type":"location","path":..,"note":..} {"type":"save","title":..}
 * Client to page: {"type":"out","data":..} {"type":"state",..} {"type":"saved","file":..,"steps":n}
 */
public final class TerminalSession implements LocalServer.Session {
    static {
        // pty4j logs through slf4j; with no provider slf4j prints a start-up warning. Keep it quiet.
        System.setProperty("slf4j.internal.verbosity", "ERROR");
    }

    private final TeachLog log;
    private final Outbox outbox;
    private final String home = System.getProperty("user.home");
    private final TerminalRecorder recorder = new TerminalRecorder(home);
    private final List<Map<String, Object>> locations = new ArrayList<>();
    private final List<Integer> locationAt = new ArrayList<>(); // dev11: how many commands were recorded before each location
    /** dev11: a note or spoken mark, and what had been recorded when it was made. */
    private record Said(int id, Map<String, Object> note, int commands, int places) {}
    private final List<Said> said = new ArrayList<>();
    private int nextNote = 1;
    private final SpeechHost speech;
    private volatile WebSocketConn page;
    private String userRc; // tests only (dev9): a start-up file in place of ~/.bashrc

    void useStartupFileForTests(String path) { userRc = path; }

    public TerminalSession(TeachLog log, Outbox outbox) {
        this.log = log;
        this.outbox = outbox;
        this.speech = new SpeechHost(log, new Speech.Listener() {
            public void command(String c) { spoken(c); }

            public void narration(Map<String, Object> n) {
                Notes.correctSpoken(n, outbox.learned());
                String text = String.valueOf(n.get("text"));
                say(n);
                tell("heard", text);
                // dev10: speech that sounds like a "keep out" rule is offered as one; only the user's click makes it
                if (soundsLikeKeepOut(text)) suggestAvoid(text);
            }
        }, this::stepCount);
    }

    /** Tests: a note as the speech model gave it. */
    void heardForTests(String text) {
        Map<String, Object> n = new LinkedHashMap<>(Map.of("kind", "NARRATION", "class", "NOTE", "text", text, "taughtBy", "stated-by-user (spoken)"));
        Notes.correctSpoken(n, outbox.learned());
        say(n);
    }

    private synchronized void say(Map<String, Object> note) {
        said.add(new Said(nextNote++, note, recorder.steps().size(), locations.size()));
    }

    /** dev11: a note typed on the page (TN01). It is never sent to the shell. */
    void typedNote(String text) {
        if (text.isBlank()) return;
        say(Notes.typed(text, home));
        log.info("typed note added");
        if (soundsLikeKeepOut(text)) suggestAvoid(Notes.clean(text, home));
    }

    /** dev11: corrects a note; blank text removes it (TN03). */
    synchronized void editNote(int id, String text) {
        for (Said s : said) {
            if (s.id() != id || !"NARRATION".equals(s.note().get("kind"))) continue;
            if (text.isBlank()) { said.remove(s); return; }
            try {
                int n = Notes.learn(s.note(), text, home, outbox.learned());
                if (n > 0) log.info("learned " + n + " phrase(s) from a correction");
            } catch (IOException e) { log.warn("learned words not saved: " + e.getMessage()); }
            Notes.edit(s.note(), text, home);
            return;
        }
    }

    private void place(Map<String, Object> l) { locationAt.add(recorder.steps().size()); locations.add(l); }

    /** dev11: steps and notes as they will be saved: keep-out rules first, then everything in the order it
     *  happened, without what a keep-out rule forbids (KO01), each note after its own step (TN04). */
    synchronized Map<String, Object> assemble(boolean clean) {
        List<Map<String, Object>> commands = recorder.steps();
        List<Object> steps = new ArrayList<>();
        int[] commandPos = new int[commands.size()];
        int[] placePos = new int[locations.size()];
        for (Map<String, Object> l : locations) if (KeepOut.isRule(l)) steps.add(new LinkedHashMap<>(l));
        int next = 0;
        for (int c = 0; c <= commands.size(); c++) {
            while (next < locations.size() && (locationAt.get(next) <= c || c == commands.size())) {
                if (!KeepOut.isRule(locations.get(next))) { steps.add(new LinkedHashMap<>(locations.get(next))); placePos[next] = steps.size(); }
                next++;
            }
            if (c < commands.size()) { steps.add(new LinkedHashMap<>(commands.get(c))); commandPos[c] = steps.size(); }
        }
        List<Object> notes = new ArrayList<>();
        for (Said s : said) {
            int after = 0;
            for (int i = 0; i < Math.min(s.commands(), commandPos.length); i++) after = Math.max(after, commandPos[i]);
            for (int i = 0; i < Math.min(s.places(), placePos.length); i++) after = Math.max(after, placePos[i]);
            Map<String, Object> n = new LinkedHashMap<>(s.note());
            n.put("afterStep", after);
            notes.add(n);
        }
        Map<String, Object> m = new LinkedHashMap<>();
        m.put("steps", steps);
        m.put("narration", notes);
        if (clean) KeepOut.clean(m);
        return m;
    }

    /** dev11: recorded commands a keep-out rule leaves out of the lesson. */
    synchronized int leftOut() {
        List<String> rules = KeepOut.rules(locations);
        int n = 0;
        for (Map<String, Object> c : recorder.steps()) if (rules.stream().anyMatch(r -> KeepOut.touches(c, r))) n++;
        return n;
    }

    private synchronized int stepCount() { return recorder.steps().size() + locations.size(); }

    public SpeechHost speech() { return speech; }

    /** A spoken command (TT27). Marks attach to the last recorded step. */
    void spoken(String c) {
        switch (c) {
            case "start teaching" -> recorder.setTeaching(true);
            case "stop teaching" -> recorder.setTeaching(false);
            case "mute" -> log.info("speech muted by voice");
            case "this is secret" -> log.info("utterance dropped: this is secret");
            default -> {
                String kind = switch (c) {
                    case "interested in this" -> "INTEREST";
                    case "check this" -> "CHECK";
                    case "summarise this" -> "SUMMARY";
                    case "never do this here" -> "AVOID";
                    default -> null;
                };
                if ("AVOID".equals(kind) && !recorder.cwd().isEmpty()) {
                    // dev10: in a terminal "here" is the current folder: a real step, not only a mark
                    avoid(recorder.cwd(), "", "SPOKEN");
                } else if (kind != null) {
                    Map<String, Object> m = new LinkedHashMap<>();
                    m.put("kind", kind);
                    m.put("via", "SPOKEN");
                    say(m);
                }
            }
        }
        tell("command", c);
    }

    private void tell(String what, String text) {
        WebSocketConn ws = page;
        if (ws == null) return;
        try {
            Map<String, Object> o = new LinkedHashMap<>();
            o.put("type", what);
            o.put("text", text);
            ws.sendText(Json.write(o));
            sendState(ws);
        } catch (IOException ignored) { /* page gone */ }
    }

    public TerminalRecorder recorder() { return recorder; }

    /** Starts the user's shell with the Teach marks installed for this session only. */
    public PtyProcess startShell() throws IOException {
        Map<String, String> env = new HashMap<>(System.getenv());
        env.put("TERM", "xterm-256color");
        env.put("CORNERMAN_TEACH", "1");
        String[] cmd;
        if (Privilege.windows()) {
            Path ps = Files.createTempFile("cornerman-teach-", ".ps1");
            Files.writeString(ps, TerminalRecorder.powershellProfile(), StandardCharsets.UTF_8);
            ps.toFile().deleteOnExit();
            cmd = new String[] {"powershell.exe", "-NoLogo", "-NoExit", "-ExecutionPolicy", "Bypass", "-File", ps.toString()};
        } else {
            Path rc = Files.createTempFile("cornerman-teach-", ".bashrc",
                PosixFilePermissions.asFileAttribute(PosixFilePermissions.fromString("rw-------")));
            Files.writeString(rc, userRc == null ? TerminalRecorder.bashRc() : TerminalRecorder.bashRc(userRc), StandardCharsets.UTF_8);
            rc.toFile().deleteOnExit();
            cmd = new String[] {"/bin/bash", "--rcfile", rc.toString(), "-i"};
        }
        log.info("starting shell " + cmd[0]);
        return new PtyProcessBuilder(cmd).setEnvironment(env).setDirectory(home)
            .setInitialColumns(120).setInitialRows(32).setConsole(false).start();
    }

    @Override
    public void run(WebSocketConn ws) throws IOException {
        PtyProcess p = startShell();
        page = ws;
        int fd = EchoProbe.slaveFd(p);
        speech.echo(() -> EchoProbe.echo(fd));
        Thread pump = new Thread(() -> pump(p, ws), "teach-pty-out");
        pump.setDaemon(true);
        pump.start();
        OutputStream toShell = p.getOutputStream();
        sendState(ws);
        try {
            String msg;
            while ((msg = ws.readText()) != null) {
                Object parsed;
                try { parsed = Json.parse(msg); } catch (RuntimeException e) { log.warn("bad message from page"); continue; }
                if (!(parsed instanceof Map<?, ?> m)) continue;
                handle(m, p, toShell, ws);
            }
        } finally {
            speech.close();
            EchoProbe.release(fd);
            page = null;
            p.destroy();
            log.info("shell stopped");
        }
    }

    private void handle(Map<?, ?> m, PtyProcess p, OutputStream toShell, WebSocketConn ws) throws IOException {
        String type = String.valueOf(m.get("type"));
        switch (type) {
            case "input" -> { toShell.write(String.valueOf(m.get("data")).getBytes(StandardCharsets.UTF_8)); toShell.flush(); }
            case "resize" -> p.setWinSize(new WinSize(num(m.get("cols"), 120), num(m.get("rows"), 32)));
            case "teach" -> { recorder.setTeaching(Boolean.TRUE.equals(m.get("on"))); log.info("teach " + (recorder.teaching() ? "on" : "off")); sendState(ws); }
            case "keepOutput" -> { recorder.setKeepOutput(Boolean.TRUE.equals(m.get("on"))); sendState(ws); }
            case "location" -> {
                Map<String, Object> l = new LinkedHashMap<>();
                l.put("kind", "LOCATION");
                l.put("path", CommandRules.generaliseHome(String.valueOf(m.get("path")), home));
                l.put("note", String.valueOf(m.get("note") == null ? "" : m.get("note")));
                synchronized (this) { place(l); }
                sendState(ws);
            }
            case "avoid" -> {
                // dev10: "never go into this folder": the path given, or the shell's current folder
                String path = m.get("path") == null ? "" : String.valueOf(m.get("path")).strip();
                if (path.isEmpty()) path = recorder.cwd();
                if (path.isEmpty()) { log.warn("avoid: no folder known yet"); sendState(ws); }
                else { avoid(path, m.get("note") == null ? "" : String.valueOf(m.get("note")), "MARKED"); sendState(ws); }
            }
            case "note" -> { typedNote(m.get("text") == null ? "" : String.valueOf(m.get("text"))); sendState(ws); }
            case "noteEdit" -> { editNote(num(m.get("id"), -1), m.get("text") == null ? "" : String.valueOf(m.get("text"))); sendState(ws); }
            case "save" -> save(ws, m.get("title") == null ? "" : String.valueOf(m.get("title")));
            case "speech" -> { speech.enable(Boolean.TRUE.equals(m.get("on")), Boolean.TRUE.equals(m.get("openMic"))); sendState(ws); }
            case "ptt" -> speech.ptt(Boolean.TRUE.equals(m.get("down")));
            default -> log.warn("unknown message type from page: " + type);
        }
    }

    /** dev10: an AVOID step for a folder: agents must not enter, list or read it. Class NEVER. */
    void avoid(String path, String note, String via) {
        Map<String, Object> a = new LinkedHashMap<>();
        a.put("kind", "AVOID");
        // dev11: a folder typed as "secret_dir" or "secret_dir/" means the one under the terminal's folder
        String typed = CommandRules.generaliseHome(path.strip(), home);
        String full = String.join("/", KeepOut.parts(typed, CommandRules.generaliseHome(recorder.cwd(), home)));
        if (full.isEmpty()) { log.warn("avoid: not a folder that can be kept out of"); return; }
        a.put("path", full.startsWith("~") || full.matches("[A-Za-z]:.*") ? full : "/" + full);
        a.put("rule", "NEVER_ENTER");
        a.put("class", "NEVER");
        a.put("note", note == null ? "" : note);
        a.put("via", via);
        synchronized (this) {
            for (Map<String, Object> l : locations) {
                if ("AVOID".equals(l.get("kind")) && a.get("path").equals(l.get("path"))) return; // said twice: one rule
            }
            place(a);
        }
        log.info("avoid rule added for a folder (" + via + ")");
    }

    /** Speech that reads as a keep-out rule. Deliberately narrow: a negation and a verb of entering or opening. */
    static boolean soundsLikeKeepOut(String text) {
        String t = " " + text.toLowerCase(java.util.Locale.ROOT).replace("'", "") + " ";
        boolean no = t.contains(" never ") || t.contains(" dont ") || t.contains(" do not ") || t.contains(" shouldnt ")
            || t.contains(" should not ") || t.contains(" must not ") || t.contains(" mustnt ") || t.contains(" keep out ");
        boolean verb = t.contains(" go ") || t.contains(" open") || t.contains(" enter") || t.contains(" touch") || t.contains(" read ")
            || t.contains(" look ") || t.contains(" keep out ");
        return no && verb;
    }

    private void suggestAvoid(String text) {
        WebSocketConn ws = page;
        if (ws == null || recorder.cwd().isEmpty()) return;
        List<String> here = KeepOut.parts(CommandRules.generaliseHome(recorder.cwd(), home), "");
        synchronized (this) {
            for (String r : KeepOut.rules(locations)) if (KeepOut.inside(KeepOut.parts(r, ""), here)) return; // already a rule
        }
        try {
            Map<String, Object> o = new LinkedHashMap<>();
            o.put("type", "suggest");
            o.put("kind", "AVOID");
            o.put("path", CommandRules.generaliseHome(recorder.cwd(), home));
            o.put("text", text);
            ws.sendText(Json.write(o));
        } catch (IOException ignored) { /* page gone */ }
    }

    public Path save(WebSocketConn ws, String title) throws IOException {
        Map<String, Object> made = assemble(true);
        List<Map<String, Object>> all = new ArrayList<>();
        for (Object o : (List<?>) made.get("steps")) all.add(asMap(o));
        List<?> heard = (List<?>) made.get("narration");
        int left = leftOut();
        String why = recorder.whyNotRecorded();
        if (all.isEmpty() && heard.isEmpty()) {
            // dev9: nothing to review; say why instead of writing an empty lesson
            log.warn("save refused: nothing recorded; " + (why.isEmpty() ? "no commands ran while recording" : why));
            if (ws != null) {
                Map<String, Object> r = new LinkedHashMap<>();
                r.put("type", "notsaved");
                r.put("reason", why.isEmpty() ? "Nothing was recorded yet: press Start teaching, then run the commands (NOTHING_RECORDED)." : why);
                ws.sendText(Json.write(r));
            }
            return null;
        }
        Map<String, Object> extra = new LinkedHashMap<>();
        extra.put("title", title);
        extra.put("host", HostIdentity.current());
        extra.put("shell", Privilege.windows() ? "powershell" : "bash");
        if (!heard.isEmpty()) extra.put("narration", new ArrayList<Object>(heard));
        Path f = outbox.write(outbox.capture("TERMINAL", all, extra));
        log.info("capture written: " + f.getFileName() + " steps=" + all.size() + " leftOut=" + left);
        if (ws != null) {
            Map<String, Object> r = new LinkedHashMap<>();
            r.put("type", "saved");
            r.put("file", f.toString());
            r.put("steps", all.size());
            r.put("leftOut", left);
            if (all.isEmpty() || !why.isEmpty()) r.put("why", why.isEmpty() ? "Only your notes were kept: no command was recorded." : why);
            ws.sendText(Json.write(r));
        }
        return f;
    }

    @SuppressWarnings("unchecked")
    private static Map<String, Object> asMap(Object o) { return (Map<String, Object>) o; }

    private void pump(PtyProcess p, WebSocketConn ws) {
        try (Reader r = new InputStreamReader(p.getInputStream(), StandardCharsets.UTF_8)) {
            char[] buf = new char[8192];
            int n;
            while ((n = r.read(buf)) > 0) {
                int before = recorder.steps().size();
                String whyBefore = recorder.whyNotRecorded();
                String shown = recorder.feed(new String(buf, 0, n));
                if (!shown.isEmpty()) {
                    Map<String, Object> o = new LinkedHashMap<>();
                    o.put("type", "out");
                    o.put("data", shown);
                    ws.sendText(Json.write(o));
                }
                if (recorder.steps().size() != before || !recorder.whyNotRecorded().equals(whyBefore)) sendState(ws);
            }
        } catch (IOException e) {
            log.info("terminal output ended: " + e.getMessage());
        } finally {
            ws.close();
        }
    }

    private void sendState(WebSocketConn ws) throws IOException {
        Map<String, Object> s = new LinkedHashMap<>();
        s.put("type", "state");
        s.put("teaching", recorder.teaching());
        List<Object> shown = shown();
        s.put("steps", shown.size());
        s.put("recorded", shown.subList(Math.max(0, shown.size() - 50), shown.size()));
        s.put("notes", shownNotes());
        s.put("diag", recorder.diag());
        s.put("why", recorder.whyNotRecorded());
        s.put("cwd", CommandRules.generaliseHome(recorder.cwd(), home));
        Speech sp = speech.speech();
        s.put("speech", sp != null && sp.enabled());
        s.put("openMic", sp != null && sp.mode() == Speech.Mode.OPEN_MIC);
        s.put("muted", sp != null && sp.muted());
        if (speech.unavailable() != null) s.put("speechNote", speech.unavailable());
        ws.sendText(Json.write(s));
    }

    /** What the page shows of the recording: the steps in saved order, as already masked by the recorder's rules
     *  and with a keep-out rule's folder left out; only the fields the rail displays, never kept output. */
    private synchronized List<Object> shown() {
        List<Map<String, Object>> commands = recorder.steps();
        List<Object> out = new ArrayList<>();
        for (Object o : (List<?>) assemble(true).get("steps")) {
            Map<String, Object> st = asMap(o);
            Map<String, Object> v = new LinkedHashMap<>();
            for (String k : List.of("kind", "form", "argv", "text", "cwd", "cwdAfter", "exit", "class", "flags", "path", "note", "rule")) {
                if (st.containsKey(k)) v.put(k, st.get(k));
            }
            if (KeepOut.isRule(st)) {
                String path = String.valueOf(st.get("path"));
                v.put("leftOut", commands.stream().filter(c -> KeepOut.touches(c, path)).count());
            }
            out.add(v);
        }
        return out;
    }

    synchronized List<Object> shownNotes() {
        List<?> placed = (List<?>) assemble(true).get("narration");
        List<Object> out = new ArrayList<>();
        for (int i = 0; i < said.size(); i++) {
            Map<String, Object> n = said.get(i).note();
            if (!"NARRATION".equals(n.get("kind"))) continue;
            Map<String, Object> v = new LinkedHashMap<>();
            v.put("id", said.get(i).id());
            v.put("text", n.get("text"));
            v.put("after", asMap(placed.get(i)).get("afterStep"));
            v.put("spoken", !Notes.TYPED.equals(n.get("taughtBy")));
            if (n.get("heardAs") != null) v.put("heardAs", n.get("heardAs"));
            String maybe = Notes.maybe(n, outbox.learned());
            if (!maybe.isEmpty()) v.put("maybe", maybe);
            out.add(v);
        }
        return out;
    }

    private static int num(Object o, int dflt) {
        if (o instanceof Number n) return n.intValue();
        try { return Integer.parseInt(String.valueOf(o)); } catch (NumberFormatException e) { return dflt; }
    }
}
