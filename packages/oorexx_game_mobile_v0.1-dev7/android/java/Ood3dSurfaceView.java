/*
 * Copyright (c) 2027 Tom Dyer, Rasen Falcon, Alchemy project.
 * Made available under the Common Public License v1.0.
 * Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).
 * A proposal to lane oodialog-3d (REQ-00018479), which owns ood3d.
 */
package com.rasenfalcon.oorexx;

import android.content.Context;
import android.opengl.GLSurfaceView;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.TimeUnit;
import javax.microedition.khronos.egl.EGLConfig;
import javax.microedition.khronos.opengles.GL10;

/**
 * ood3d's Android host: one viewport over a control.  The command text goes to the core as it
 * comes from OodScene3D, and a picture is drawn when one is asked for (RENDERMODE_WHEN_DIRTY).
 * Android drops the GL context when the app leaves the screen.  The view then tells "lost", and
 * the scene has to be sent whole again: OodScene3D cannot do that yet (asked in REQ-00018479).
 */
final class Ood3dSurfaceView extends GLSurfaceView implements GLSurfaceView.Renderer {
    static { System.loadLibrary("ood3dandroid"); }
    private static native String begin();
    private static native String exec(byte[] batch);
    private static native int render(int vp, int w, int h);
    private static native String pick(int vp, float x, float y, int w, int h);

    private final int id;
    private final int vp;
    private final ArrayList<byte[]> waiting = new ArrayList<>();
    private String faults = "";
    private int width, height;
    private boolean begun;

    Ood3dSurfaceView(Context context, int id, int vp) {
        super(context);
        this.id = id;
        this.vp = vp;
        setEGLContextClientVersion(3);
        setEGLConfigChooser(8, 8, 8, 8, 24, 8);
        setPreserveEGLContextOnPause(true);
        setRenderer(this);
        setRenderMode(RENDERMODE_WHEN_DIRTY);
    }

    /** g3d.frame: answers what the core refused in the batches before this one, "" for nothing. */
    String frame(String batch) {
        String answer;
        synchronized (waiting) {
            if (!batch.isEmpty()) {
                waiting.add(batch.getBytes(StandardCharsets.US_ASCII));
            }
            answer = faults;
            faults = "";
        }
        requestRender();
        return answer;
    }

    /** g3d.pick: waits for the GL thread, a second at most; not from the GL thread itself. */
    String pickAt(final float x, final float y) throws InterruptedException {
        final String[] found = {"0"};
        final CountDownLatch done = new CountDownLatch(1);
        queueEvent(new Runnable() {
            @Override public void run() {
                found[0] = pick(vp, x, y, width, height);
                done.countDown();
            }
        });
        done.await(1, TimeUnit.SECONDS);
        return found[0];
    }

    @Override public void onSurfaceCreated(GL10 gl, EGLConfig config) {
        String why = begin();
        synchronized (waiting) {
            if (!why.isEmpty()) {
                faults = "ERR 0 begin: " + why;
            }
        }
        if (begun) {
            RexxHost.postNativeEvent(id + "\u001flost\u001f");
        }
        begun = true;
    }

    @Override public void onSurfaceChanged(GL10 gl, int w, int h) {
        width = w;
        height = h;
    }

    @Override public void onDrawFrame(GL10 gl) {
        ArrayList<byte[]> now;
        synchronized (waiting) {
            now = new ArrayList<>(waiting);
            waiting.clear();
        }
        StringBuilder refused = new StringBuilder();
        for (byte[] batch : now) {
            refused.append(exec(batch));
        }
        render(vp, width, height);
        if (refused.length() > 0) {
            synchronized (waiting) {
                faults = faults + refused;
            }
        }
    }
}
