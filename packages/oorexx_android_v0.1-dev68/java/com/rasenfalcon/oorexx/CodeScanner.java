/*
 * Copyright (c) 2027 Tom Dyer, Rasen Falcon, Alchemy project.
 * Made available under the Common Public License v1.0.
 * Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).
 * It calls the ZXing decoder (zxing/, Apache License 2.0), which is not changed.
 */
package com.rasenfalcon.oorexx;

import android.app.Activity;
import android.app.Application;
import android.app.Dialog;
import android.content.DialogInterface;
import android.content.pm.PackageManager;
import android.graphics.Bitmap;
import android.graphics.BitmapFactory;
import android.graphics.Canvas;
import android.graphics.ImageFormat;
import android.graphics.Paint;
import android.hardware.Camera;
import android.os.Bundle;
import android.os.Handler;
import android.os.HandlerThread;
import android.os.Looper;
import android.view.Gravity;
import android.view.Surface;
import android.view.SurfaceHolder;
import android.view.SurfaceView;
import android.view.View;
import android.view.ViewGroup;
import android.widget.Button;
import android.widget.FrameLayout;
import android.widget.TextView;
import com.google.zxing.Result;
import java.util.List;

/**
 * A bar code read by the camera (operation scan.open) or from a picture (scan.file); scan.cls is
 * the Rexx side.  The camera's picture fills the screen until a code is read, Back is pressed or the app
 * is left.  Pictures are looked at in memory and dropped: none is kept and none leaves the phone.
 *
 * The answer: "+KIND TEXT", the text as hexadecimal UTF-8 (a code can hold any character);
 * "" when the person went back; "-" and why not.
 *
 * android.hardware.Camera is Android's older interface: it is still in every version, and for one picture after
 * another it needs a fraction of what the newer one does.
 */
final class CodeScanner implements SurfaceHolder.Callback, Camera.PreviewCallback, Application.ActivityLifecycleCallbacks {
    interface Answer { void scanned(String token, String answer); }

    private final Activity activity;
    private final Answer answer;
    private final Handler ui = new Handler(Looper.getMainLooper());
    private String token;                // of the scan that is open, or null
    private Dialog dialog;
    private SurfaceView preview;
    private FrameLayout place;
    private Camera camera;
    private int cameraId, turn, wide, high;
    private HandlerThread thread;
    private Handler worker;
    private CodeReader reader;
    private boolean lit;
    private String before = "";
    private int frames;

    CodeScanner(Activity activity, Answer answer) {
        this.activity = activity;
        this.answer = answer;
    }

    private static String told(Result result) {
        StringBuilder out = new StringBuilder("+").append(result.getBarcodeFormat().name()).append(' ');
        for (byte b : result.getText().getBytes(java.nio.charset.StandardCharsets.UTF_8)) {
            out.append(String.format("%02X", b & 0xff));
        }
        return out.toString();
    }

    /** A code in a picture file. */
    static String file(String path, String kinds) {
        CodeReader reader = new CodeReader(kinds);
        BitmapFactory.Options options = new BitmapFactory.Options();
        options.inJustDecodeBounds = true;
        BitmapFactory.decodeFile(path, options);
        if (options.outWidth <= 0) {
            return "-it is no picture that can be read";
        }
        options.inJustDecodeBounds = false;
        options.inSampleSize = Math.max(1, Math.max(options.outWidth, options.outHeight) / 2000);
        Bitmap picture = BitmapFactory.decodeFile(path, options);
        if (picture == null) {
            return "-it is no picture that can be read";
        }
        int w = picture.getWidth(), h = picture.getHeight();
        int[] dots = new int[w * h];
        picture.getPixels(dots, 0, w, 0, 0, w, h);
        picture.recycle();
        byte[] bright = new byte[w * h];
        for (int i = 0; i < dots.length; i++) {
            int c = dots[i];
            bright[i] = (c >>> 24) < 128 ? (byte) 255      // (what is clear is paper)
                    : (byte) ((((c >> 16) & 255) + 2 * ((c >> 8) & 255) + (c & 255)) / 4);
        }
        Result result = reader.squares(bright, w, h);
        if (result == null) {
            result = reader.lines(bright, w, h);
        }
        if (result == null) {            // (a code of lines that lies on its side)
            result = reader.lines(CodeReader.quarter(bright, w, h), h, w);
        }
        return result == null ? "" : told(result);
    }

    void open(String newToken, String kinds, String hint, String lightText, String closeText) {
        if (token != null) {
            throw new IllegalArgumentException("a scan is open already");
        }
        reader = new CodeReader(kinds);
        token = newToken;
        before = "";
        frames = 0;
        lit = false;
        if (activity.checkSelfPermission(android.Manifest.permission.CAMERA) != PackageManager.PERMISSION_GRANTED) {
            end("-the camera has not been allowed");
            return;
        }
        int count = Camera.getNumberOfCameras();
        if (count == 0) {
            end("-this device has no camera");
            return;
        }
        cameraId = 0;
        for (int i = count - 1; i >= 0; i--) {
            Camera.CameraInfo info = new Camera.CameraInfo();
            Camera.getCameraInfo(i, info);
            if (info.facing == Camera.CameraInfo.CAMERA_FACING_BACK) {
                cameraId = i;
            }
        }
        thread = new HandlerThread("codes");
        thread.start();
        worker = new Handler(thread.getLooper());
        dialog = new Dialog(activity, android.R.style.Theme_Black_NoTitleBar);
        place = new FrameLayout(activity);
        preview = new SurfaceView(activity);
        preview.getHolder().addCallback(this);
        place.addView(preview, new FrameLayout.LayoutParams(1, 1, Gravity.CENTER));
        place.addView(new View(activity) {
            private final Paint paint = new Paint();
            @Override protected void onDraw(Canvas canvas) {
                float d = getResources().getDisplayMetrics().density;
                float w = Math.min(getWidth() * 0.84f, 420 * d), h = Math.min(w * 0.62f, getHeight() * 0.5f);
                float l = (getWidth() - w) / 2, t = (getHeight() - h) / 2, arm = 28 * d;
                paint.setColor(0xFFFFFFFF);
                paint.setStrokeWidth(4 * d);
                paint.setStrokeCap(Paint.Cap.ROUND);
                for (int i = 0; i < 4; i++) {
                    float x = i % 2 == 0 ? l : l + w, y = i < 2 ? t : t + h;
                    canvas.drawLine(x, y, x + (i % 2 == 0 ? arm : -arm), y, paint);
                    canvas.drawLine(x, y, x, y + (i < 2 ? arm : -arm), paint);
                }
            }
        }, new FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT));
        int pad = (int) (16 * activity.getResources().getDisplayMetrics().density);
        TextView text = new TextView(activity);
        text.setText(hint);
        text.setTextColor(0xFFFFFFFF);
        text.setTextSize(18);
        text.setGravity(Gravity.CENTER);
        text.setBackgroundColor(0x99000000);
        text.setPadding(pad, pad, pad, pad);
        place.addView(text, new FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT, Gravity.TOP));
        Button close = new Button(activity);
        close.setText(closeText);
        close.setOnClickListener(new View.OnClickListener() {
            @Override public void onClick(View v) { end(""); }
        });
        FrameLayout.LayoutParams at = new FrameLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT, Gravity.BOTTOM | Gravity.END);
        at.setMargins(pad, pad, pad, pad);
        place.addView(close, at);
        if (activity.getPackageManager().hasSystemFeature(PackageManager.FEATURE_CAMERA_FLASH)) {
            Button light = new Button(activity);
            light.setText(lightText);
            light.setOnClickListener(new View.OnClickListener() {
                @Override public void onClick(View v) { light(!lit); }
            });
            at = new FrameLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT, Gravity.BOTTOM | Gravity.START);
            at.setMargins(pad, pad, pad, pad);
            place.addView(light, at);
        }
        place.addOnLayoutChangeListener(new View.OnLayoutChangeListener() {
            @Override public void onLayoutChange(View v, int l, int t, int r, int b, int ol, int ot, int or, int ob) {
                if (r - l != or - ol || b - t != ob - ot) {
                    ui.post(new Runnable() { @Override public void run() { fit(); } });
                }
            }
        });
        dialog.setContentView(place);
        dialog.setOnCancelListener(new DialogInterface.OnCancelListener() {
            @Override public void onCancel(DialogInterface d) { end(""); }
        });
        activity.getApplication().registerActivityLifecycleCallbacks(this);
        dialog.show();
    }

    /** Main thread, at any time: the scan is over, with this answer. */
    void end(String said) {
        if (token == null) {
            return;
        }
        String mine = token;
        token = null;
        activity.getApplication().unregisterActivityLifecycleCallbacks(this);
        release();
        if (thread != null) {
            thread.quitSafely();
            thread = null;
        }
        if (dialog != null) {
            dialog.dismiss();
            dialog = null;
        }
        answer.scanned(mine, said);
    }

    private void release() {
        if (camera != null) {
            camera.setPreviewCallbackWithBuffer(null);
            camera.stopPreview();
            camera.release();
            camera = null;
        }
    }

    private void light(boolean on) {
        if (camera == null) {
            return;
        }
        try {
            Camera.Parameters p = camera.getParameters();
            List<String> modes = p.getSupportedFlashModes();
            String mode = on ? Camera.Parameters.FLASH_MODE_TORCH : Camera.Parameters.FLASH_MODE_OFF;
            if (modes != null && modes.contains(mode)) {
                p.setFlashMode(mode);
                camera.setParameters(p);
                lit = on;
            }
        } catch (RuntimeException e) {
            // no light: the scan goes on
        }
    }

    /** The camera's picture upright, its shape kept, filling the screen. */
    private void fit() {
        if (camera == null || preview == null || place.getWidth() == 0) {
            return;
        }
        int at;
        switch (activity.getWindowManager().getDefaultDisplay().getRotation()) {
            case Surface.ROTATION_90: at = 90; break;
            case Surface.ROTATION_180: at = 180; break;
            case Surface.ROTATION_270: at = 270; break;
            default: at = 0;
        }
        Camera.CameraInfo info = new Camera.CameraInfo();
        Camera.getCameraInfo(cameraId, info);
        boolean front = info.facing == Camera.CameraInfo.CAMERA_FACING_FRONT;
        turn = front ? (info.orientation + at) % 360 : (info.orientation - at + 360) % 360;
        camera.setDisplayOrientation(front ? (360 - turn) % 360 : turn);
        int w = turn % 180 == 0 ? wide : high, h = turn % 180 == 0 ? high : wide;
        float scale = Math.max((float) place.getWidth() / w, (float) place.getHeight() / h);
        FrameLayout.LayoutParams size = (FrameLayout.LayoutParams) preview.getLayoutParams();
        size.width = Math.round(w * scale);
        size.height = Math.round(h * scale);
        preview.setLayoutParams(size);
    }

    @Override public void surfaceCreated(SurfaceHolder holder) {
        if (token == null || camera != null) {
            return;
        }
        try {
            camera = Camera.open(cameraId);
            Camera.Parameters p = camera.getParameters();
            Camera.Size best = null;
            for (Camera.Size one : p.getSupportedPreviewSizes()) {
                if (best == null || Math.abs(one.width * one.height - 1920 * 1080) < Math.abs(best.width * best.height - 1920 * 1080)) {
                    best = one;
                }
            }
            wide = best.width;
            high = best.height;
            p.setPreviewSize(wide, high);
            p.setPreviewFormat(ImageFormat.NV21);
            List<String> focus = p.getSupportedFocusModes();
            for (String mode : new String[] {Camera.Parameters.FOCUS_MODE_CONTINUOUS_PICTURE, Camera.Parameters.FOCUS_MODE_CONTINUOUS_VIDEO,
                    Camera.Parameters.FOCUS_MODE_MACRO, Camera.Parameters.FOCUS_MODE_AUTO}) {
                if (focus != null && focus.contains(mode)) {
                    p.setFocusMode(mode);
                    break;
                }
            }
            camera.setParameters(p);
            camera.setPreviewDisplay(holder);
            camera.addCallbackBuffer(new byte[wide * high * 3 / 2]);
            camera.setPreviewCallbackWithBuffer(this);
            fit();
            camera.startPreview();
        } catch (Exception e) {          // (another app has the camera, or it does not start)
            end("-the camera could not be started");
        }
    }

    @Override public void surfaceChanged(SurfaceHolder holder, int format, int w, int h) { }

    @Override public void surfaceDestroyed(SurfaceHolder holder) { release(); }

    /** One picture at a time: the next is asked for when this one has been looked at. */
    @Override public void onPreviewFrame(final byte[] data, final Camera from) {
        final int w = wide, h = high, how = turn;
        final boolean upright = frames++ % 2 == 0;      // lines that stand, then lines that lie
        final Handler mine = worker;
        if (data == null || token == null || mine == null) {
            return;
        }
        final String scan = token;
        mine.post(new Runnable() {
            @Override public void run() {
                boolean turned = upright == (how % 180 != 0);
                byte[] bright = turned ? CodeReader.quarter(data, w, h) : data;
                int bw = turned ? h : w, bh = turned ? w : h;
                Result found = upright ? reader.squares(bright, bw, bh) : null;
                final Result result = found != null ? found : reader.lines(bright, bw, bh);
                ui.post(new Runnable() {
                    @Override public void run() {
                        if (token == null || !token.equals(scan)) {
                            return;
                        }
                        if (result != null) {
                            String said = told(result);
                            // lines have at most one check digit: they count when read twice alike
                            boolean sure = CodeReader.isSquare(result);
                            if (sure || said.equals(before)) {
                                end(said);
                                return;
                            }
                            before = said;
                        }
                        if (camera == from) {
                            from.addCallbackBuffer(data);
                        }
                    }
                });
            }
        });
    }

    @Override public void onActivityPaused(Activity a) {
        if (a == activity) { end(""); }
    }
    @Override public void onActivityDestroyed(Activity a) {
        if (a == activity) { end(""); }
    }
    @Override public void onActivityCreated(Activity a, Bundle b) { }
    @Override public void onActivityStarted(Activity a) { }
    @Override public void onActivityResumed(Activity a) { }
    @Override public void onActivityStopped(Activity a) { }
    @Override public void onActivitySaveInstanceState(Activity a, Bundle b) { }
}
