/*
 * Copyright (c) 2027 Tom Dyer, Rasen Falcon, Alchemy project.
 * Made available under the Common Public License v1.0.
 * Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).
 */
package com.rasenfalcon.oorexx;

import android.content.Context;
import android.graphics.Bitmap;
import android.graphics.Canvas;
import android.graphics.Color;
import android.graphics.Paint;
import android.graphics.Rect;
import android.graphics.RectF;
import android.view.MotionEvent;
import android.view.SurfaceHolder;
import android.view.SurfaceView;
import java.util.ArrayList;

/**
 * A game's screen for android.cls (view kind "surface"; REQ-00018477).  GameScene keeps the
 * sprites; this draws them on a thread of its own with the phone's graphics processor, once a
 * screen refresh while anything moves, and not at all while nothing does.
 */
final class GameSurfaceView extends SurfaceView implements SurfaceHolder.Callback, Runnable {
    private final int id;
    private final GameScene scene = new GameScene();
    private final Object wake = new Object();
    private boolean dirty = true;
    private volatile boolean alive;
    private Thread painter;
    private volatile float fitScale = 1, fitLeft, fitTop;
    private long drawn, spent, worst;

    GameSurfaceView(Context context, int id) {
        super(context);
        this.id = id;
        getHolder().addCallback(this);
        setFocusable(false);
    }

    private static long micros() {
        return System.nanoTime() / 1000;
    }

    /** surface.frame: any thread. */
    void frame(int ms, String[] commands, int from) {
        scene.frame(ms, commands, from, micros());
        synchronized (wake) {
            dirty = true;
            wake.notifyAll();
        }
    }

    /** surface.stats: pictures drawn, mean and worst microseconds for one. */
    synchronized String stats() {
        return drawn + " " + (drawn == 0 ? 0 : spent / drawn) + " " + worst;
    }

    private void tell(String event, String extra) {
        RexxHost.postNativeEvent(id + "\u001f" + event + "\u001f" + extra);
    }

    @Override public void surfaceCreated(SurfaceHolder holder) {
        alive = true;
        dirty = true;
        painter = new Thread(this, "game-surface-" + id);
        painter.start();
        tell("resume", "");
    }

    /** Drawn again, moving or not. */
    private void again() {
        synchronized (wake) {
            dirty = true;
            wake.notifyAll();
        }
    }

    /** The new size reaches the screen a little after it is told: a game that stands still is drawn
     *  again then, or a part of it stays black (seen in the emulator, on turning back upright). */
    @Override public void surfaceChanged(SurfaceHolder holder, int format, int width, int height) {
        again();
        for (int after : new int[] {100, 400, 1200}) {
            postDelayed(new Runnable() {
                @Override public void run() { again(); }
            }, after);
        }
    }

    /** Android takes the surface away when this returns: the painter must have ended. */
    @Override public void surfaceDestroyed(SurfaceHolder holder) {
        alive = false;
        synchronized (wake) {
            wake.notifyAll();
        }
        boolean waiting = true;
        while (waiting) {
            try {
                painter.join();
                waiting = false;
            } catch (InterruptedException again) {
                // the wait has to end with the painter
            }
        }
        tell("pause", "");
    }

    @Override public void run() {
        final ArrayList<GameScene.Sprite> sprites = new ArrayList<>();
        final float[] view = new float[3];
        final Paint paint = new Paint(Paint.ANTI_ALIAS_FLAG | Paint.FILTER_BITMAP_FLAG);
        final RectF box = new RectF();
        final Rect part = new Rect();
        boolean moving = false;
        while (alive) {
            synchronized (wake) {
                while (alive && !dirty && !moving) {
                    try {
                        wake.wait();
                    } catch (InterruptedException end) {
                        return;
                    }
                }
                dirty = false;
            }
            if (!alive) {
                return;
            }
            Canvas canvas;
            try {
                canvas = getHolder().lockHardwareCanvas();      // (waits for the screen's refresh)
            } catch (IllegalStateException gone) {
                canvas = null;
            }
            if (canvas == null) {               // nothing to draw on for a moment, as in a turn: again shortly
                synchronized (wake) {           // (found by lane game-mobile, REQ-00018651)
                    dirty = true;
                }
                try {
                    Thread.sleep(10);
                } catch (InterruptedException end) {
                    return;
                }
                continue;
            }
            long began = micros();
            try {
                moving = scene.settle(began, sprites, view);
                paint(canvas, sprites, view, paint, box, part);
            } finally {
                long took = micros() - began;
                getHolder().unlockCanvasAndPost(canvas);
                synchronized (this) {
                    drawn++;
                    spent += took;
                    worst = Math.max(worst, took);
                }
            }
        }
    }

    private void paint(Canvas canvas, ArrayList<GameScene.Sprite> sprites, float[] view, Paint paint, RectF box, Rect part) {
        float scale = Math.min(canvas.getWidth() / scene.width, canvas.getHeight() / scene.height);
        fitScale = scale;
        fitLeft = (canvas.getWidth() - scene.width * scale) / 2;
        fitTop = (canvas.getHeight() - scene.height * scale) / 2;
        canvas.drawColor(Color.BLACK);
        canvas.save();
        canvas.translate(fitLeft, fitTop);
        canvas.scale(scale, scale);
        canvas.clipRect(0, 0, scene.width, scene.height);
        canvas.drawColor(scene.background);
        canvas.scale(view[2], view[2]);
        canvas.translate(-view[0], -view[1]);
        paint.setStyle(Paint.Style.FILL);
        for (GameScene.Sprite s : sprites) {
            float[] n = s.now;
            paint.setColor(s.colour);
            boolean turned = n[4] != 0;
            if (turned) {
                canvas.save();
                canvas.rotate(n[4], n[0] + n[2] / 2, n[1] + n[3] / 2);
            }
            box.set(n[0], n[1], n[0] + n[2], n[1] + n[3]);
            switch (s.kind) {
                case 'R': canvas.drawRect(box, paint); break;
                case 'E': canvas.drawOval(box, paint); break;
                case 'T':
                    paint.setTextSize(s.size);
                    paint.setTextAlign(s.align.equals("CENTER") ? Paint.Align.CENTER
                            : s.align.equals("RIGHT") ? Paint.Align.RIGHT : Paint.Align.LEFT);
                    canvas.drawText(s.name, n[0], n[1] - paint.ascent(), paint);
                    break;
                case 'I': {
                    Bitmap picture = CanvasView.images.get(s.name);
                    if (picture == null || picture.isRecycled()) {
                        break;
                    }
                    int w = s.sw > 0 ? s.sw : picture.getWidth(), h = s.sh > 0 ? s.sh : picture.getHeight();
                    part.set(s.sx, s.sy, s.sx + w, s.sy + h);
                    paint.setColor(0xFFFFFFFF);
                    canvas.drawBitmap(picture, part, box, paint);
                    break;
                }
                default: break;
            }
            if (turned) {
                canvas.restore();
            }
        }
        canvas.restore();
    }

    private void finger(StringBuilder to, String what, MotionEvent e, int index) {
        if (to.length() > 0) {
            to.append('|');
        }
        to.append(what).append(' ').append(e.getPointerId(index)).append(' ')
                .append(Math.round((e.getX(index) - fitLeft) / fitScale * 10) / 10f).append(' ')
                .append(Math.round((e.getY(index) - fitTop) / fitScale * 10) / 10f);
    }

    /** Every finger, in the stage's units: "down 0 120.5 300", several apart by "|". */
    @Override public boolean onTouchEvent(MotionEvent e) {
        StringBuilder extra = new StringBuilder();
        switch (e.getActionMasked()) {
            case MotionEvent.ACTION_DOWN:
                if (getParent() != null) {
                    getParent().requestDisallowInterceptTouchEvent(true);
                }
                finger(extra, "down", e, 0);
                break;
            case MotionEvent.ACTION_POINTER_DOWN: finger(extra, "down", e, e.getActionIndex()); break;
            case MotionEvent.ACTION_POINTER_UP: finger(extra, "up", e, e.getActionIndex()); break;
            case MotionEvent.ACTION_UP: finger(extra, "up", e, 0); break;
            case MotionEvent.ACTION_MOVE:
                for (int i = 0; i < e.getPointerCount(); i++) { finger(extra, "move", e, i); }
                break;
            case MotionEvent.ACTION_CANCEL:
                for (int i = 0; i < e.getPointerCount(); i++) { finger(extra, "cancel", e, i); }
                break;
            default: return true;
        }
        tell("touch", extra.toString());
        return true;
    }
}
