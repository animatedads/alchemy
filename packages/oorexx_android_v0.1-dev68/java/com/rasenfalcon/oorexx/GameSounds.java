/*
 * Copyright (c) 2027 Tom Dyer, Rasen Falcon, Alchemy project.
 * Made available under the Common Public License v1.0.
 * Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).
 */
package com.rasenfalcon.oorexx;

import android.app.Activity;
import android.app.Application;
import android.content.Context;
import android.media.AudioAttributes;
import android.media.SoundPool;
import android.os.Bundle;
import android.os.VibrationEffect;
import android.os.Vibrator;
import java.util.HashMap;

/**
 * A game's short sounds (operations sound.start, load, play, loop, stop, end) and the phone's buzz
 * (device.vibrate).  SoundPool keeps them unpacked and plays up to sixteen at once.  It knows no
 * game: Rexx says what is heard and when.  All calls on the main thread, as every operation is.
 * They fall silent while the app is off the screen.
 */
final class GameSounds implements Application.ActivityLifecycleCallbacks, SoundPool.OnLoadCompleteListener {
    private final Activity activity;
    private SoundPool pool;
    private final HashMap<String, Integer> sounds = new HashMap<>();     // name -> SoundPool's number
    private final HashMap<Integer, Boolean> ready = new HashMap<>();
    private final HashMap<Integer, float[]> early = new HashMap<>();     // asked for before it was unpacked
    private final HashMap<String, java.util.ArrayList<Integer>> streams = new HashMap<>();    // name -> its streams
    // SoundPool cuts a sound off at 1 MB unpacked: a longer one is played from its file
    private static final long SHORT = 900000;
    private final java.util.HashSet<String> music = new java.util.HashSet<>();
    private final HashMap<String, String> longOnes = new HashMap<>();
    private final HashMap<String, java.util.ArrayList<android.media.MediaPlayer>> players = new HashMap<>();

    GameSounds(Activity activity) {
        this.activity = activity;
    }

    void start() {
        end();
        pool = new SoundPool.Builder().setMaxStreams(32).setAudioAttributes(new AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_GAME).setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION).build()).build();
        pool.setOnLoadCompleteListener(this);
        activity.getApplication().registerActivityLifecycleCallbacks(this);
    }

    void end() {
        if (pool == null) {
            return;
        }
        activity.getApplication().unregisterActivityLifecycleCallbacks(this);
        pool.release();
        pool = null;
        sounds.clear();
        ready.clear();
        early.clear();
        streams.clear();
        for (String name : new java.util.ArrayList<>(players.keySet())) {
            endPlayers(name);
        }
        longOnes.clear();
        music.clear();
    }

    private void endPlayers(String name) {
        java.util.ArrayList<android.media.MediaPlayer> mine = players.remove(name);
        if (mine != null) {
            for (android.media.MediaPlayer one : mine) {
                one.release();
            }
        }
    }

    private void playLong(final String name, String file, float[] how) {
        final android.media.MediaPlayer player = new android.media.MediaPlayer();
        try {
            player.setAudioAttributes(new AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_GAME)
                    .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC).build());
            player.setDataSource(file);
            player.prepare();
        } catch (java.io.IOException e) {
            player.release();
            throw new IllegalArgumentException("the sound " + name + " cannot be played: " + e.getMessage());
        }
        player.setVolume(how[0], how[1]);
        player.setLooping(how[2] != 0);
        if (!players.containsKey(name)) {
            players.put(name, new java.util.ArrayList<android.media.MediaPlayer>());
        }
        players.get(name).add(player);
        player.setOnCompletionListener(new android.media.MediaPlayer.OnCompletionListener() {
            @Override public void onCompletion(android.media.MediaPlayer done) {
                java.util.ArrayList<android.media.MediaPlayer> mine = players.get(name);
                if (mine != null && mine.remove(done)) {
                    done.release();
                }
            }
        });
        player.start();
    }

    private void players(boolean on) {
        for (java.util.ArrayList<android.media.MediaPlayer> mine : players.values()) {
            for (android.media.MediaPlayer one : mine) {
                if (on) { one.start(); } else { one.pause(); }
            }
        }
    }

    private SoundPool started() {
        if (pool == null) {
            start();                    // (ooDialog's Play asks for no start)
        }
        return pool;
    }

    void load(String name, String file) {
        if (!new java.io.File(file).canRead()) {
            throw new IllegalArgumentException("the sound file " + file + " cannot be read");
        }
        stop(name);
        Integer before = sounds.remove(name);
        if (before != null) {
            ready.remove(before);
            started().unload(before);
        }
        longOnes.remove(name);
        started();
        if (new java.io.File(file).length() > SHORT) {
            longOnes.put(name, file);
        } else {
            sounds.put(name, started().load(file, 1));
        }
    }

    void play(String name, float volume, float pan, boolean again) {
        Integer sound = sounds.get(name);
        if (longOnes.containsKey(name)) {
            playLong(name, longOnes.get(name), new float[] {volume * Math.min(1, 1 - pan), volume * Math.min(1, 1 + pan), again ? 1 : 0});
            return;
        }
        if (sound == null) {
            throw new IllegalArgumentException("no sound is called " + name);
        }
        float[] how = {volume * Math.min(1, 1 - pan), volume * Math.min(1, 1 + pan), again ? -1 : 0};
        if (!ready.containsKey(sound)) {
            early.put(sound, how);
            return;
        }
        begin(name, sound, how);
    }

    private void begin(String name, int sound, float[] how) {
        java.util.ArrayList<Integer> mine = streams.get(name);
        if (mine == null) {
            mine = new java.util.ArrayList<>();
            streams.put(name, mine);
        }
        mine.add(started().play(sound, how[0], how[1], music.contains(name) ? 2 : 1, (int) how[2], 1f));
        if (mine.size() > 32) {
            mine.remove(0);             // (the pool plays thirty-two: an older one is over)
        }
    }

    /** Stopped and forgotten; a name that is not known is no fault. */
    void unload(String name) {
        if (pool == null) {
            return;
        }
        stop(name);
        longOnes.remove(name);
        music.remove(name);
        Integer sound = sounds.remove(name);
        if (sound != null) {
            ready.remove(sound);
            pool.unload(sound);
        }
    }

    /** Music keeps its streams when more sounds are asked for than can be played at once: the pool ends the less urgent first. */
    void music(String name, boolean yes) {
        if (yes) {
            music.add(name);
        } else {
            music.remove(name);
        }
    }

    void stop(String name) {
        endPlayers(name);
        java.util.ArrayList<Integer> mine = streams.remove(name);
        if (mine != null) {
            for (Integer stream : mine) {
                started().stop(stream);
            }
        }
        Integer sound = sounds.get(name);
        if (sound != null) {
            early.remove(sound);
        }
    }

    /** Without the permission VIBRATE in the manifest this does nothing: a game does not end for a buzz. */
    void vibrate(int ms) {
        if (activity.checkSelfPermission(android.Manifest.permission.VIBRATE) != android.content.pm.PackageManager.PERMISSION_GRANTED) {
            return;
        }
        Vibrator v = (Vibrator) activity.getSystemService(Context.VIBRATOR_SERVICE);
        if (v != null && v.hasVibrator()) {
            v.vibrate(VibrationEffect.createOneShot(ms, VibrationEffect.DEFAULT_AMPLITUDE));
        }
    }

    @Override public void onLoadComplete(SoundPool from, int sound, int status) {
        if (from != pool || status != 0) {
            return;
        }
        ready.put(sound, Boolean.TRUE);
        float[] how = early.remove(sound);
        if (how != null) {
            for (String name : sounds.keySet()) {
                if (sounds.get(name).intValue() == sound) {
                    begin(name, sound, how);
                    break;
                }
            }
        }
    }

    @Override public void onActivityPaused(Activity a) {
        if (a == activity && pool != null) { pool.autoPause(); players(false); }
    }
    @Override public void onActivityResumed(Activity a) {
        if (a == activity && pool != null) { pool.autoResume(); players(true); }
    }
    @Override public void onActivityDestroyed(Activity a) {
        if (a == activity) { end(); }
    }
    @Override public void onActivityCreated(Activity a, Bundle b) { }
    @Override public void onActivityStarted(Activity a) { }
    @Override public void onActivityStopped(Activity a) { }
    @Override public void onActivitySaveInstanceState(Activity a, Bundle b) { }
}
