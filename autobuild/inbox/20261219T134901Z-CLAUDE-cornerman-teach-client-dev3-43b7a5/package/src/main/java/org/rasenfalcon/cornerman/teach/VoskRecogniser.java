/* Cornerman Teach client. Architecture: Tom Dyer. Coding: Claude (Opus 5.5), 19 Dec 2026. */
package org.rasenfalcon.cornerman.teach;

import org.vosk.LibVosk;
import org.vosk.LogLevel;
import org.vosk.Model;
import org.vosk.Recognizer;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;

/**
 * Vosk 0.3.45, offline (decision S1). Audio stays in memory; nothing is written or sent (TT23).
 * The model is not shipped in git: its folder comes from CORNERMAN_TEACH_VOSK_MODEL or
 * ~/.cornerman-teach/models/vosk-model-small-en-us-0.15.
 */
public final class VoskRecogniser implements Recogniser {
    private final Recognizer rec;

    private VoskRecogniser(Recognizer rec) { this.rec = rec; }

    public static Path modelDir() {
        String env = System.getenv("CORNERMAN_TEACH_VOSK_MODEL");
        if (env != null && !env.isBlank()) return Path.of(env);
        return Path.of(System.getProperty("user.home"), ".cornerman-teach", "models", "vosk-model-small-en-us-0.15");
    }

    /** One shared model per process; loading it costs about a second and some 300 MB. */
    public static synchronized Model model(Path dir) throws IOException {
        if (shared == null) {
            if (!Files.isDirectory(dir.resolve("am"))) throw new IOException("speech model not found at " + dir);
            LibVosk.setLogLevel(LogLevel.WARNINGS);
            shared = new Model(dir.toString());
        }
        return shared;
    }

    private static Model shared;

    /** Free narration, with per-word confidence. */
    public static VoskRecogniser narration(Model m) throws IOException {
        Recognizer r = new Recognizer(m, SAMPLE_RATE);
        r.setWords(true);
        return new VoskRecogniser(r);
    }

    /** Restricted to the given phrases (plus [unk] for anything else). */
    public static VoskRecogniser grammar(Model m, List<String> phrases) throws IOException {
        List<Object> g = new ArrayList<>(phrases);
        g.add("[unk]");
        Recognizer r = new Recognizer(m, SAMPLE_RATE, Json.write(g));
        r.setWords(true);
        return new VoskRecogniser(r);
    }

    @Override
    public Utterance accept(byte[] pcm, int len) {
        return rec.acceptWaveForm(pcm, len) ? parse(rec.getResult()) : null;
    }

    @Override
    public Utterance flush() {
        Utterance u = parse(rec.getFinalResult());
        rec.reset();
        return u;
    }

    @SuppressWarnings("unchecked")
    static Utterance parse(String json) {
        Map<String, Object> m = (Map<String, Object>) Json.parse(json);
        String text = String.valueOf(m.getOrDefault("text", "")).strip();
        List<Word> words = new ArrayList<>();
        Object r = m.get("result");
        if (r instanceof List<?> l) {
            for (Object o : l) {
                Map<String, Object> w = (Map<String, Object>) o;
                Object c = w.get("conf");
                words.add(new Word(String.valueOf(w.get("word")), c instanceof Number n ? n.doubleValue() : 1.0));
            }
        }
        return new Utterance(text, words);
    }

    @Override
    public void close() { rec.close(); }
}
