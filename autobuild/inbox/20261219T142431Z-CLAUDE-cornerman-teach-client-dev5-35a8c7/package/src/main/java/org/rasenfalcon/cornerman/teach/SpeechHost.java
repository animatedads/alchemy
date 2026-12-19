/* Cornerman Teach client. Architecture: Tom Dyer. Coding: Claude (Opus 5.5), 19 Dec 2026. */
package org.rasenfalcon.cornerman.teach;

import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.function.IntSupplier;

/**
 * Speech for one teaching session: loads the model only when the user switches speech on,
 * opens the microphone only while it is on, and keeps the narration notes for the capture.
 */
public final class SpeechHost implements AutoCloseable {
    private final TeachLog log;
    private final Speech.Listener sink;
    private final IntSupplier stepCount;
    private final List<Map<String, Object>> notes = new ArrayList<>();
    private Speech speech;
    private Microphone mic;
    private String unavailable;
    private java.util.function.Supplier<EchoProbe.State> echo = () -> EchoProbe.State.UNKNOWN;
    private java.util.function.BooleanSupplier secretFocus = () -> false;

    /** Terminal echo source for TT24; applied now and to a Speech created later. */
    public synchronized void echo(java.util.function.Supplier<EchoProbe.State> e) { echo = e; if (speech != null) speech.echo(e); }

    /** Secret-field focus source for TT24. */
    public synchronized void secretFocus(java.util.function.BooleanSupplier f) { secretFocus = f; if (speech != null) speech.secretFocus(f); }

    public SpeechHost(TeachLog log, Speech.Listener sink, IntSupplier stepCount) {
        this.log = log;
        this.sink = sink;
        this.stepCount = stepCount;
    }

    /** For tests: a host around a ready Speech, no microphone. */
    SpeechHost(TeachLog log, Speech ready) {
        this.log = log;
        this.sink = null;
        this.stepCount = () -> 0;
        this.speech = ready;
    }

    public synchronized List<Map<String, Object>> notes() { return new ArrayList<>(notes); }

    public synchronized String unavailable() { return unavailable; }

    public synchronized Speech speech() { return speech; }

    /** Switches speech on or off (TT21: it starts off). Returns false, with a reason, if it cannot start. */
    public synchronized boolean enable(boolean on, boolean openMic) {
        if (!on) {
            if (speech != null) speech.setEnabled(false);
            if (mic != null) { mic.close(); mic = null; }
            return true;
        }
        try {
            if (speech == null) {
                var model = VoskRecogniser.model(VoskRecogniser.modelDir());
                speech = new Speech(VoskRecogniser.narration(model), VoskRecogniser.grammar(model, Speech.PHRASES),
                    new Speech.Listener() {
                        public void command(String c) { if (sink != null) sink.command(c); }

                        public void narration(Map<String, Object> n) {
                            synchronized (SpeechHost.this) { notes.add(n); }
                            if (sink != null) sink.narration(n);
                        }
                    }, stepCount);
                speech.echo(echo);
                speech.secretFocus(secretFocus);
            }
        } catch (Exception | UnsatisfiedLinkError e) {
            unavailable = "speech is unavailable: " + e.getMessage();
            log.warn(unavailable);
            return false;
        }
        speech.setMode(openMic ? Speech.Mode.OPEN_MIC : Speech.Mode.PUSH_TO_TALK);
        speech.setMuted(false);
        speech.setEnabled(true);
        if (mic == null) {
            mic = new Microphone(speech, log);
            if (!mic.start()) {
                mic = null;
                speech.setEnabled(false);
                unavailable = "no microphone";
                return false;
            }
        }
        unavailable = null;
        log.info("speech on, " + (openMic ? "open mic" : "push-to-talk"));
        return true;
    }

    public synchronized void ptt(boolean down) { if (speech != null) speech.ptt(down); }

    @Override
    public synchronized void close() { enable(false, false); }
}
