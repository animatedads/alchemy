/* Cornerman Teach client: TT27 and narration against the real Vosk model and synthetic voices.
 * Local evidence (the model is not in git). Usage: SpeechLive FIXTURE_DIR (model from CORNERMAN_TEACH_VOSK_MODEL).
 * Architecture: Tom Dyer. Coding: Claude (Opus 5.5), 19 Dec 2026. */
package org.rasenfalcon.cornerman.teach;

import org.vosk.Model;

import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.TreeMap;

public final class SpeechLive {
    static int pass, fail;

    static void check(String id, boolean ok, String what) {
        if (ok) pass++; else fail++;
        System.out.println((ok ? "PASS " : "FAIL ") + id + " " + what);
    }

    public static void main(String[] args) throws Exception {
        Path dir = Path.of(args[0]);
        Model model = VoskRecogniser.model(VoskRecogniser.modelDir());
        Map<String, int[]> perVoice = new TreeMap<>();
        List<String> misses = new ArrayList<>();
        try (var files = Files.list(dir)) {
            for (Path pcm : files.filter(p -> p.getFileName().toString().startsWith("cmd_") && p.toString().endsWith(".pcm")).sorted().toList()) {
                String name = pcm.getFileName().toString();
                String voice = name.substring(4, name.lastIndexOf('_'));
                String want = Files.readString(Path.of(pcm.toString().replace(".pcm", ".txt"))).strip();
                List<String> heard = new ArrayList<>();
                List<Map<String, Object>> notes = new ArrayList<>();
                Speech s = speech(model, heard, notes);
                play(s, Files.readAllBytes(pcm));
                boolean ok = heard.contains(want);
                int[] c = perVoice.computeIfAbsent(voice, k -> new int[2]);
                c[1]++;
                if (ok) c[0]++; else misses.add(voice + ": '" + want + "' heard " + heard + " narration " + notes);
                if (want.equals("this is secret")) {
                    check("TT25-live", notes.isEmpty(), voice + ": saying 'this is secret' leaves no narration");
                }
            }
        }
        for (Map.Entry<String, int[]> e : perVoice.entrySet()) {
            System.out.println("MEASURE TT27 voice " + e.getKey() + ": " + e.getValue()[0] + " of " + e.getValue()[1] + " commands recognised");
        }
        for (String m : misses) System.out.println("MISS " + m);
        int[] us = perVoice.getOrDefault("en-us", new int[] {0, 0});
        check("TT27", us[1] == 8 && us[0] == 8, "all eight commands recognised from the synthetic en-us voice");
        // narration
        try (var files = Files.list(dir)) {
            for (Path pcm : files.filter(p -> p.getFileName().toString().startsWith("say_") && p.toString().endsWith(".pcm")).sorted().toList()) {
                String name = pcm.getFileName().toString();
                String said = Files.readString(Path.of(pcm.toString().replace(".pcm", ".txt"))).strip();
                List<String> heard = new ArrayList<>();
                List<Map<String, Object>> notes = new ArrayList<>();
                Speech s = speech(model, heard, notes);
                play(s, Files.readAllBytes(pcm));
                String got = notes.isEmpty() ? "" : String.valueOf(notes.get(0).get("text"));
                System.out.println("MEASURE narration " + name + ": said '" + said + "' -> '" + got + "' wer=" + String.format("%.2f", wer(said, got)));
                if (said.startsWith("my card number")) {
                    String[] gw = got.split("\\s+");
                    int run = 0, worst = 0;
                    for (String x : gw) { run = Speech.numberish(x, true) ? run + 1 : 0; worst = Math.max(worst, run); }
                    check("TT26-live", worst < 2 && got.contains("<SECRET>") && !notes.toString().contains("CONSTANT"),
                        name + ": the spoken card number survives in no form (no two number or sound-alike words in a row), and it is a NOTE");
                }
            }
        }
        System.out.println("RESULT pass=" + pass + " fail=" + fail);
        System.exit(fail == 0 ? 0 : 1);
    }

    static Speech speech(Model model, List<String> heard, List<Map<String, Object>> notes) throws Exception {
        Speech s = new Speech(VoskRecogniser.narration(model), VoskRecogniser.grammar(model, Speech.PHRASES),
            new Speech.Listener() {
                public void command(String c) { heard.add(c); }

                public void narration(Map<String, Object> n) { notes.add(new LinkedHashMap<>(n)); }
            }, () -> 0);
        s.setEnabled(true);
        return s;
    }

    /** Holds push-to-talk, plays the recording with a little silence either side, releases. */
    static void play(Speech s, byte[] pcm) {
        byte[] silence = new byte[3200 * 3];
        s.ptt(true);
        s.feed(silence, silence.length);
        for (int i = 0; i < pcm.length; i += 3200) s.feed(slice(pcm, i), Math.min(3200, pcm.length - i));
        s.feed(silence, silence.length);
        s.ptt(false);
    }

    static byte[] slice(byte[] b, int from) {
        byte[] out = new byte[Math.min(3200, b.length - from)];
        System.arraycopy(b, from, out, 0, out.length);
        return out;
    }

    static double wer(String ref, String hyp) {
        String[] r = ref.split("\\s+"), h = hyp.isEmpty() ? new String[0] : hyp.split("\\s+");
        int[][] d = new int[r.length + 1][h.length + 1];
        for (int i = 0; i <= r.length; i++) d[i][0] = i;
        for (int j = 0; j <= h.length; j++) d[0][j] = j;
        for (int i = 1; i <= r.length; i++)
            for (int j = 1; j <= h.length; j++)
                d[i][j] = Math.min(Math.min(d[i - 1][j] + 1, d[i][j - 1] + 1), d[i - 1][j - 1] + (r[i - 1].equals(h[j - 1]) ? 0 : 1));
        return r.length == 0 ? 0 : (double) d[r.length][h.length] / r.length;
    }
}
