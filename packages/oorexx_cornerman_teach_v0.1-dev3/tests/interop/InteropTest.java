/* Cornerman Teach: the real Java client (cornerman_teach_client 0.1-dev7) against the ooRexx server side
 * (oorexx_cornerman_teach 0.1-dev1) through a pipe in place of HTTPS. Proves SR08 with real approvals:
 * the client's canonical JSON, SHA-256 and Ed25519 signatures are verified and sealed by ooRexx; and the
 * wire protocol cornerman.teach.sync/1 end to end (pair, sync, resend, conflict, erase, serve).
 * Architecture: Tom Dyer. Code: Claude (Opus 5.5), 19 Dec 2026.
 * Usage: java -cp CLIENT_CLASSES:. org.rasenfalcon.cornerman.teach.InteropTest WORKDIR rexx tests/with_crypto.rex tests/interop/teach_pipe.rex */
package org.rasenfalcon.cornerman.teach;

import java.io.BufferedReader;
import java.io.IOException;
import java.io.InputStreamReader;
import java.io.OutputStreamWriter;
import java.io.Writer;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.attribute.PosixFilePermission;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;

public final class InteropTest {
    static int pass, fail;

    static void check(String id, boolean ok, String what) {
        if (ok) pass++; else fail++;
        System.out.println((ok ? "PASS " : "FAIL ") + id + " " + what);
    }

    /** The ooRexx server side behind a pipe. */
    static final class Pipe implements AutoCloseable {
        final Process p;
        final Writer out;
        final BufferedReader in;
        int lastStatus;

        Pipe(List<String> argv, Path store) throws IOException {
            List<String> a = new ArrayList<>(argv);
            a.add(store.toString());
            ProcessBuilder pb = new ProcessBuilder(a);
            pb.redirectError(ProcessBuilder.Redirect.INHERIT);
            p = pb.start();
            out = new OutputStreamWriter(p.getOutputStream(), StandardCharsets.UTF_8);
            in = new BufferedReader(new InputStreamReader(p.getInputStream(), StandardCharsets.UTF_8));
        }

        @SuppressWarnings("unchecked")
        synchronized Map<String, Object> call(String path, String auth, Map<String, Object> body) throws IOException {
            Map<String, Object> req = new LinkedHashMap<>();
            req.put("path", path);
            req.put("auth", auth == null ? "" : auth);
            req.put("body", body);
            out.write(Json.write(req) + "\n");
            out.flush();
            while (true) {
                String line = in.readLine();
                if (line == null) throw new IOException("server pipe closed");
                if (!line.matches("^[0-9]{3} \\{.*")) { System.out.println("  server: " + line); continue; }
                lastStatus = Integer.parseInt(line.substring(0, 3));
                return (Map<String, Object>) Json.parse(line.substring(4));
            }
        }

        /** A door: non-200 is an IOException, as the HTTPS transport makes it (the entry stays queued). */
        SyncClient.Transport transport(String token) {
            return (path, body) -> {
                Map<String, Object> r = call(path, token == null ? "" : "Bearer " + token, body);
                if (lastStatus != 200) throw new IOException("HTTP " + lastStatus);
                return r;
            };
        }

        @Override public void close() throws IOException {
            out.close();
            try { p.waitFor(); } catch (InterruptedException e) { Thread.currentThread().interrupt(); }
        }
    }

    static Map<String, Object> f(Object... kv) {
        Map<String, Object> m = new LinkedHashMap<>();
        for (int i = 0; i < kv.length; i += 2) m.put(String.valueOf(kv[i]), kv[i + 1]);
        return m;
    }

    static Map<String, Object> capture(String title) {
        Map<String, Object> nav = f("kind", "NAVIGATE", "url", "https://shop.example/kettle");
        Map<String, Object> interest = f("kind", "INTEREST", "locator", f("label", "Kettle price", "origin", "PAGE-DERIVED"),
            "pageText", "Kettle 1.7 \u2113, \u00a329.99 \u2014 \"best\" \\ deal\u0001");
        Map<String, Object> check = f("kind", "CHECK", "locator", f("label", "Price", "origin", "PAGE-DERIVED"), "userNote", "under 30 \ud83d\udcb7");
        return f("schema", Outbox.SCHEMA, "id", "lesson-" + System.nanoTime(), "kind", "BROWSER", "title", title,
            "steps", new ArrayList<Object>(List.of(nav, interest, check)));
    }

    @SuppressWarnings("unchecked")
    public static void main(String[] args) throws Exception {
        Path work = Path.of(args[0]);
        List<String> server = Arrays.asList(args).subList(1, args.length);
        Files.createDirectories(work);
        Path base = Files.createTempDirectory(work, "device-a");
        Path baseB = Files.createTempDirectory(work, "device-b");
        TeachLog log = new TeachLog(base.resolve("teach.log"), System.out, "interop");
        Library lib = new Library(base, log);
        Library libB = new Library(baseB, log);
        String account = "tom@personal.example";
        try (Pipe cm = new Pipe(server, work.resolve("store"))) {
            // ---- pairing (PR01-PR03 across the wire)
            String code = String.valueOf(cm.call("/_test/issueCode", "", f("account", account, "profile", "personal")).get("code"));
            Map<String, Object> pr = PairClient.pair(lib, base, "https://cornerman.interop.test", code.toLowerCase(), cm.transport(null), log);
            Path pf = base.resolve("pairing.json");
            Map<String, Object> pairing = (Map<String, Object>) Json.parse(Files.readString(pf));
            Set<PosixFilePermission> perms = Files.getPosixFilePermissions(pf);
            check("IN01", "PAIRED".equals(pr.get("status")) && lib.device().deviceId().equals(pr.get("deviceId"))
                && String.valueOf(pairing.get("token")).length() == 64 && perms.equals(Set.of(PosixFilePermission.OWNER_READ, PosixFilePermission.OWNER_WRITE)),
                "the client pairs with the ooRexx side; both compute the same device id; pairing.json is owner only");
            check("IN02", !Files.readString(base.resolve("teach.log")).contains(String.valueOf(pairing.get("token"))), "the token is not in the client's log");
            Map<String, Object> again = PairClient.pair(libB, baseB, "https://cornerman.interop.test", code, cm.transport(null), log);
            check("IN03", "REFUSED".equals(again.get("status")) && "CODE_UNKNOWN".equals(again.get("reason")), "the code was single use");
            String token = String.valueOf(pairing.get("token"));

            // ---- a lesson with every escape the canonical form has, edited twice, approved, synced (SR08)
            String title = "Caf\u00e9 \"kettle\" \\ watch\t\u00fcber \ud83d\ude00 line\nbreak";
            String id = lib.importCapture(capture(title));
            lib.edit(id, f("whatThisDoes", "tells me when the kettle is under \u00a330"));
            lib.edit(id, f("title", title + " v3"));
            lib.approve(id);
            SyncClient sync = new SyncClient(lib, log, cm.transport(token));
            Map<String, Object> s1 = sync.syncOnce();
            Map<String, Object> st = lib.state(id);
            check("SR08", "SEALED".equals(st.get("state")) && String.valueOf(st.get("receipt")).length() == 64 && "DONE".equals(s1.get("status")),
                "a real approval (version 3, unicode, quotes, backslash, tab, newline, control and astral characters) is verified and sealed by ooRexx");

            // ---- the same entry sent again: same answer (TT32)
            Map<String, Object> v3 = lib.version(id, 3);
            String sha3 = Canon.sha256(v3);
            Map<String, Object> entry = f("type", "version", "lessonId", id, "version", 3L, "sha256", sha3, "prev", v3.get("prev"),
                "deviceId", lib.device().deviceId(), "signature", lib.device().sign(DeviceKey.approvalText(id, 3, sha3)), "body", v3);
            Map<String, Object> re = cm.call("/teach/sync", "Bearer " + token, entry);
            check("TT32", "SEALED".equals(re.get("status")) && String.valueOf(st.get("receipt")).equals(re.get("receipt")),
                "the same version sent again is answered with the same receipt");

            // ---- tampered body
            Map<String, Object> bad = (Map<String, Object>) Json.parse(Json.write(entry));
            ((Map<String, Object>) ((Map<String, Object>) bad.get("body")).get("lesson")).put("title", "changed after approval");
            Map<String, Object> rb = cm.call("/teach/sync", "Bearer " + token, bad);
            check("SR02", "REFUSED".equals(rb.get("status")) && "DIGEST_MISMATCH".equals(rb.get("reason")), "a body changed after approval is refused");

            // ---- an agent is served the lesson exactly as taught
            String agent = String.valueOf(cm.call("/_test/agent", "", f("account", account)).get("token"));
            Map<String, Object> got = cm.call("/_test/mcp", "", f("token", agent, "tool", "teach.for", "args", f("url", "https://shop.example/anything")));
            List<Object> ls = (List<Object>) got.get("lessons");
            Map<String, Object> l0 = ls.isEmpty() ? Map.of() : (Map<String, Object>) ls.get(0);
            Map<String, Object> appr = (Map<String, Object>) l0.getOrDefault("approval", Map.of());
            check("SV01", ls.size() == 1 && (title + " v3").equals(l0.get("title")) && sha3.equals(l0.get("sha256"))
                && DeviceKey.verify(lib.device().publicKey(), String.valueOf(appr.get("text")), String.valueOf(appr.get("signature"))),
                "teach.for serves the lesson byte-exact, with an approval the client's own key verifies");
            Map<String, Object> dt = cm.call("/_test/mcp", "", f("token", token, "tool", "teach.for", "args", f("url", "https://shop.example/")));
            check("TT09", "DEVICE_TOKEN_NOT_ALLOWED".equals(dt.get("error")), "the app's token cannot read lessons");

            // ---- version 4 on the head (chain across the wire), then a rival on the old head (TT33)
            lib.edit(id, f("whatThisDoes", "tells me when the kettle is under \u00a325"));
            lib.approve(id);
            sync.syncOnce();
            check("SR05a", "SEALED".equals(lib.state(id).get("state")) && Library.num(lib.state(id).get("head")) == 4,
                "version 4, built on Cornerman's head, is sealed");
            String code2 = String.valueOf(cm.call("/_test/issueCode", "", f("account", account, "profile", "personal")).get("code"));
            PairClient.pair(libB, baseB, "https://cornerman.interop.test", code2, cm.transport(null), log);
            String tokenB = String.valueOf(((Map<String, Object>) Json.parse(Files.readString(baseB.resolve("pairing.json")))).get("token"));
            Map<String, Object> rivalBody = (Map<String, Object>) Json.parse(Json.write(v3));
            rivalBody.put("version", 4L);
            rivalBody.put("prev", sha3);
            ((Map<String, Object>) rivalBody.get("lesson")).put("title", "rival edit on device B");
            String shaR = Canon.sha256(rivalBody);
            Map<String, Object> rival = f("type", "version", "lessonId", id, "version", 4L, "sha256", shaR, "prev", sha3,
                "deviceId", libB.device().deviceId(), "signature", libB.device().sign(DeviceKey.approvalText(id, 4, shaR)), "body", rivalBody);
            Map<String, Object> rc = cm.call("/teach/sync", "Bearer " + tokenB, rival);
            check("TT33", "CONFLICT".equals(rc.get("status")) && String.valueOf(lib.state(id).get("headSha256")).equals(rc.get("head")),
                "a version on a stale head is CONFLICT naming Cornerman's head");

            // ---- delete on the device: erase queued and sent (TT35, SR07)
            lib.delete(id);
            Map<String, Object> s3 = sync.syncOnce();
            Map<String, Object> gone = cm.call("/_test/mcp", "", f("token", agent, "tool", "teach.lesson", "args", f("id", id)));
            check("SR07", "DONE".equals(s3.get("status")) && lib.queue().isEmpty() && "NOT_FOUND".equals(gone.get("error")),
                "deleting on the device erases the lesson on the ooRexx side");

            // ---- a bad token leaves entries queued (401 is UNCERTAIN to the client)
            String id2 = lib.importCapture(capture("second lesson"));
            lib.approve(id2);
            Map<String, Object> s4 = new SyncClient(lib, log, cm.transport("00".repeat(32))).syncOnce();
            check("HT01", "PARTIAL".equals(s4.get("status")) && lib.queue().size() == 1, "with a wrong token the entry stays queued");
        }
        System.out.println("interop: " + pass + " PASS, " + fail + " FAIL");
        System.exit(fail == 0 ? 0 : 1);
    }
}
