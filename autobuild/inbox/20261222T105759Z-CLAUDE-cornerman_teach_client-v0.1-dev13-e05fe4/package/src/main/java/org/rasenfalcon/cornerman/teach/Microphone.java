/* Cornerman Teach client. Architecture: Tom Dyer. Coding: Claude (Opus 5.5), 19 Dec 2026. */
package org.rasenfalcon.cornerman.teach;

import javax.sound.sampled.AudioFormat;
import javax.sound.sampled.AudioSystem;
import javax.sound.sampled.DataLine;
import javax.sound.sampled.LineUnavailableException;
import javax.sound.sampled.TargetDataLine;

/**
 * The microphone, opened only while speech is switched on. 16 kHz, 16-bit, mono, little-endian,
 * read in 100 ms chunks straight into Speech.feed. The buffer is reused; nothing is kept (TT23).
 */
public final class Microphone implements AutoCloseable {
    private final Speech speech;
    private final TeachLog log;
    private TargetDataLine line;
    private Thread reader;
    private volatile boolean running;

    public Microphone(Speech speech, TeachLog log) {
        this.speech = speech;
        this.log = log;
    }

    public static AudioFormat format() {
        return new AudioFormat(Recogniser.SAMPLE_RATE, 16, 1, true, false);
    }

    public synchronized boolean start() {
        if (running) return true;
        try {
            DataLine.Info info = new DataLine.Info(TargetDataLine.class, format());
            if (!AudioSystem.isLineSupported(info)) {
                log.warn("no microphone that records 16 kHz mono; speech stays off");
                return false;
            }
            line = (TargetDataLine) AudioSystem.getLine(info);
            line.open(format(), 6400);
            line.start();
        } catch (LineUnavailableException | IllegalArgumentException | SecurityException e) {
            log.warn("microphone unavailable: " + e.getMessage());
            return false;
        }
        running = true;
        reader = new Thread(() -> {
            byte[] buf = new byte[3200];
            while (running) {
                int n = line.read(buf, 0, buf.length);
                if (n > 0) speech.feed(buf, n);
            }
        }, "teach-mic");
        reader.setDaemon(true);
        reader.start();
        log.info("microphone on");
        return true;
    }

    @Override
    public synchronized void close() {
        if (!running) return;
        running = false;
        line.stop();
        line.close();
        log.info("microphone off");
    }
}
