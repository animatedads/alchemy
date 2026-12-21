/* Cornerman Teach client. Architecture: Tom Dyer. Coding: Claude (Opus 5.5), 19 Dec 2026. */
package org.rasenfalcon.cornerman.teach;

import java.util.List;

/**
 * A speech recogniser fed 16 kHz, 16-bit, mono little-endian PCM in memory. Two are used:
 * one for free narration and one restricted to the fixed command grammar (sphere ct.speech).
 * Implementations never write audio anywhere (TT23).
 */
public interface Recogniser extends AutoCloseable {
    int SAMPLE_RATE = 16_000;

    /** One recognised word with the engine's confidence, 0..1. */
    record Word(String text, double conf) { }

    /** A finished utterance; empty text means silence or nothing recognised. */
    record Utterance(String text, List<Word> words) { }

    /** Feeds audio; returns a finished utterance when the engine ends one, else null. */
    Utterance accept(byte[] pcm, int len);

    /** Ends the current utterance (push-to-talk released) and returns what was heard, if anything. */
    Utterance flush();

    @Override
    void close();
}
