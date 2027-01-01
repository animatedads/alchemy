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
    private final HashMap<String, Integer> streams = new HashMap<>();    // name -> its last stream

    GameSounds(Activity activity) {
        this.activity = activity;
    }

    void start() {
        end();
        pool = new SoundPool.Builder().setMaxStreams(16).setAudioAttributes(new AudioAttributes.Builder()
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
    }

    private SoundPool started() {
        if (pool == null) {
            throw new IllegalStateException("sound.start comes first");
        }
        return pool;
    }

    void load(String name, String file) {
        if (!new java.io.File(file).canRead()) {
            throw new IllegalArgumentException("the sound file " + file + " cannot be read");
        }
        sounds.put(name, started().load(file, 1));
    }

    void play(String name, float volume, float pan, boolean again) {
        Integer sound = sounds.get(name);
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
        streams.put(name, started().play(sound, how[0], how[1], 1, (int) how[2], 1f));
    }

    void stop(String name) {
        Integer stream = streams.remove(name);
        if (stream != null) {
            started().stop(stream);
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
        if (a == activity && pool != null) { pool.autoPause(); }
    }
    @Override public void onActivityResumed(Activity a) {
        if (a == activity && pool != null) { pool.autoResume(); }
    }
    @Override public void onActivityDestroyed(Activity a) {
        if (a == activity) { end(); }
    }
    @Override public void onActivityCreated(Activity a, Bundle b) { }
    @Override public void onActivityStarted(Activity a) { }
    @Override public void onActivityStopped(Activity a) { }
    @Override public void onActivitySaveInstanceState(Activity a, Bundle b) { }
}
