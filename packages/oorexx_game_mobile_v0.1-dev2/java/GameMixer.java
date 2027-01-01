/*
 * GameMixer.java -- a game's sounds on one open line of Java's own sound system.
 * Copyright (c) 2027 Tom Dyer, Rasen Falcon, Alchemy project.  CPL 1.0.
 * Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).
 *
 * Why not a javax.sound Clip for each sound: a Clip played again soon after its end was not heard
 * (1 January 2027, Java 21, ALSA over PulseAudio: one of four plays), and nothing said so.
 * Here one thread adds up what is playing and the line never stops.
 * Called from ooRexx through BSF4ooRexx (GameSound.cls, GameJavaSound).
 */
import java.io.File;
import java.util.ArrayList;
import java.util.Iterator;
import java.util.concurrent.ConcurrentHashMap;
import javax.sound.sampled.AudioFormat;
import javax.sound.sampled.AudioInputStream;
import javax.sound.sampled.AudioSystem;
import javax.sound.sampled.SourceDataLine;

public final class GameMixer implements Runnable {
    private static final int RATE = 44100, BLOCK = 256, VOICES = 16;

    private static final class Voice {
        String name;
        float[] sound;                     // left, right, left, ...
        int at;
        float left, right;
        boolean again;
    }

    private final ConcurrentHashMap<String, float[]> sounds = new ConcurrentHashMap<>();
    private final ArrayList<Voice> voices = new ArrayList<>();
    private final SourceDataLine line;
    private volatile boolean alive = true;

    public GameMixer() throws Exception {
        AudioFormat format = new AudioFormat(RATE, 16, 2, true, false);
        line = AudioSystem.getSourceDataLine(format);
        line.open(format, BLOCK * 4 * 8);  // eight blocks: about 46 ms behind at most
        line.start();
        Thread mixer = new Thread(this, "game-mixer");
        mixer.setDaemon(true);
        mixer.setPriority(Thread.MAX_PRIORITY);
        mixer.start();
    }

    /** A WAV file of any rate, in 16 bits, one channel or two. */
    public void load(String name, String file) throws Exception {
        try (AudioInputStream in = AudioSystem.getAudioInputStream(new File(file))) {
            AudioFormat f = in.getFormat();
            int channels = f.getChannels();
            if (f.getSampleSizeInBits() != 16 || channels > 2 || !f.getEncoding().equals(AudioFormat.Encoding.PCM_SIGNED) || f.isBigEndian()) {
                throw new IllegalArgumentException(file + ": a 16-bit WAV of one or two channels is needed, not " + f);
            }
            byte[] bytes = in.readAllBytes();
            int frames = bytes.length / (2 * channels);
            int wanted = (int) ((long) frames * RATE / (long) f.getSampleRate());
            float[] sound = new float[wanted * 2];
            for (int i = 0; i < wanted; i++) {
                double from = i * (double) f.getSampleRate() / RATE;
                int a = Math.min((int) from, frames - 1), b = Math.min(a + 1, frames - 1);
                float part = (float) (from - a);
                for (int c = 0; c < 2; c++) {
                    int at = channels == 2 ? c : 0;
                    sound[i * 2 + c] = sample(bytes, a * channels + at) * (1 - part) + sample(bytes, b * channels + at) * part;
                }
            }
            sounds.put(name, sound);
        }
    }

    private static float sample(byte[] bytes, int at) {
        return ((bytes[at * 2] & 0xFF) | (bytes[at * 2 + 1] << 8)) / 32768f;
    }

    /** volume 0 to 1, pan -1 to 1, again 1 for a loop.  Numbers as text: that is what ooRexx has. */
    public void sound(String name, String volume, String pan, String again) {
        Voice v = new Voice();
        v.name = name;
        v.sound = sounds.get(name);
        float level = Float.parseFloat(volume), side = Float.parseFloat(pan);
        v.left = level * Math.min(1, 1 - side);
        v.right = level * Math.min(1, 1 + side);
        v.again = again.equals("1");
        if (v.sound == null || v.sound.length == 0) {
            return;
        }
        synchronized (voices) {
            if (voices.size() >= VOICES) {
                voices.remove(0);          // (the oldest gives way)
            }
            voices.add(v);
        }
    }

    public void silence(String name) {
        synchronized (voices) {
            for (Iterator<Voice> i = voices.iterator(); i.hasNext();) {
                if (i.next().name.equals(name)) { i.remove(); }
            }
        }
    }

    public void end() {
        alive = false;
    }

    @Override public void run() {
        float[] sum = new float[BLOCK * 2];
        byte[] out = new byte[BLOCK * 4];
        while (alive) {
            java.util.Arrays.fill(sum, 0);
            synchronized (voices) {
                for (Iterator<Voice> i = voices.iterator(); i.hasNext();) {
                    Voice v = i.next();
                    for (int k = 0; k < sum.length; k += 2) {
                        if (v.at >= v.sound.length) {
                            if (!v.again) { break; }
                            v.at = 0;
                        }
                        sum[k] += v.sound[v.at++] * v.left;
                        sum[k + 1] += v.sound[v.at++] * v.right;
                    }
                    if (v.at >= v.sound.length && !v.again) { i.remove(); }
                }
            }
            for (int k = 0; k < sum.length; k++) {
                int s = Math.round(Math.max(-1f, Math.min(1f, sum[k])) * 32767);
                out[k * 2] = (byte) s;
                out[k * 2 + 1] = (byte) (s >> 8);
            }
            line.write(out, 0, out.length);    // (waits until there is room: this is the mixer's clock)
        }
        line.stop();
        line.close();
    }
}
