/*
 * Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.
 * Made available under the Common Public License v1.0.
 * Architecture: Tom Dyer.  Coding: Claude (Fable 5.2).
 */
package com.rasenfalcon.oorexx;

import android.content.Context;
import android.graphics.Bitmap;
import android.graphics.Canvas;
import android.graphics.Color;
import android.graphics.Paint;
import android.graphics.Path;
import android.graphics.RectF;
import android.view.View;
import java.io.File;
import java.io.FileOutputStream;
import java.io.IOException;
import java.io.OutputStream;

/**
 * A drawing surface for android.cls (view kind "canvas").  It keeps a picture:
 * each command paints into it and stays, so a program sends only what is new
 * (a stroke's next piece), not the whole picture again.  Commands, one a
 * field, numbers in pixels:
 *   C #rrggbb | #aarrggbb   the colour          W n       the line width
 *   S n                     the text size       X         all of it in the colour
 *   L x1 y1 x2 y2           a line              P x y x y ...   lines through points
 *   R x y w h   F x y w h   a rectangle: outline, filled
 *   O x y w h   E x y w h   an oval: outline, filled
 *   T x y text              a text, x y its baseline's start
 */
final class CanvasView extends View {
    private Bitmap picture;
    private Canvas onPicture;
    private final Paint paint = new Paint(Paint.ANTI_ALIAS_FLAG);
    private final Paint blit = new Paint(Paint.FILTER_BITMAP_FLAG);
    private int background = Color.WHITE;

    CanvasView(Context context) {
        super(context);
        paint.setColor(Color.BLACK);
        paint.setStrokeWidth(3);
        paint.setStrokeCap(Paint.Cap.ROUND);
        paint.setStrokeJoin(Paint.Join.ROUND);
        paint.setTextSize(32);
    }

    /** The picture is as large as the view has ever been; what was drawn is kept. */
    private void ensure(int width, int height) {
        if (width <= 0 || height <= 0) {
            return;
        }
        if (picture != null && picture.getWidth() >= width && picture.getHeight() >= height) {
            return;
        }
        int w = Math.max(width, picture == null ? 0 : picture.getWidth());
        int h = Math.max(height, picture == null ? 0 : picture.getHeight());
        Bitmap larger = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888);
        Canvas canvas = new Canvas(larger);
        canvas.drawColor(background);
        if (picture != null) {
            canvas.drawBitmap(picture, 0, 0, null);
            picture.recycle();
        }
        picture = larger;
        onPicture = canvas;
    }

    @Override protected void onSizeChanged(int w, int h, int oldW, int oldH) {
        ensure(w, h);
    }

    @Override protected void onDraw(Canvas canvas) {
        if (picture != null) {
            canvas.drawBitmap(picture, 0, 0, blit);
        } else {
            canvas.drawColor(background);
        }
    }

    private static float n(String[] p, int i) {
        return i < p.length ? Float.parseFloat(p[i]) : 0;
    }

    /** Main thread: the commands from FROM on are painted. */
    void draw(String[] fields, int from) {
        ensure(Math.max(getWidth(), getLayoutParams() == null ? 0 : getLayoutParams().width),
                Math.max(getHeight(), getLayoutParams() == null ? 0 : getLayoutParams().height));
        if (onPicture == null) {
            throw new IllegalStateException("the canvas has no size yet: place it first");
        }
        for (int i = from; i < fields.length; i++) {
            String command = fields[i];
            if (command.isEmpty()) {
                continue;
            }
            char what = command.charAt(0);
            String rest = command.length() > 2 ? command.substring(2) : "";
            if (what == 'T') {
                String[] p = rest.split(" ", 3);
                paint.setStyle(Paint.Style.FILL);
                onPicture.drawText(p.length > 2 ? p[2] : "", n(p, 0), n(p, 1), paint);
                continue;
            }
            String[] p = rest.trim().isEmpty() ? new String[0] : rest.trim().split(" +");
            switch (what) {
                case 'C': paint.setColor(Color.parseColor(p[0])); break;
                case 'W': paint.setStrokeWidth(n(p, 0)); break;
                case 'S': paint.setTextSize(n(p, 0)); break;
                case 'X': background = paint.getColor(); onPicture.drawColor(background); break;
                case 'L':
                    paint.setStyle(Paint.Style.STROKE);
                    onPicture.drawLine(n(p, 0), n(p, 1), n(p, 2), n(p, 3), paint);
                    break;
                case 'P': {
                    if (p.length < 2) {
                        break;
                    }
                    paint.setStyle(Paint.Style.STROKE);
                    if (p.length < 4) {
                        onPicture.drawPoint(n(p, 0), n(p, 1), paint);
                        break;
                    }
                    Path path = new Path();
                    path.moveTo(n(p, 0), n(p, 1));
                    for (int k = 2; k + 1 < p.length; k += 2) {
                        path.lineTo(n(p, k), n(p, k + 1));
                    }
                    onPicture.drawPath(path, paint);
                    break;
                }
                case 'R': case 'F':
                    paint.setStyle(what == 'R' ? Paint.Style.STROKE : Paint.Style.FILL);
                    onPicture.drawRect(n(p, 0), n(p, 1), n(p, 0) + n(p, 2), n(p, 1) + n(p, 3), paint);
                    break;
                case 'O': case 'E':
                    paint.setStyle(what == 'O' ? Paint.Style.STROKE : Paint.Style.FILL);
                    onPicture.drawOval(new RectF(n(p, 0), n(p, 1), n(p, 0) + n(p, 2), n(p, 1) + n(p, 3)), paint);
                    break;
                default:
                    throw new IllegalArgumentException("the canvas has no command " + what);
            }
        }
        invalidate();
    }

    /** The picture, the view's part of it, as a PNG file. */
    void save(String path) throws IOException {
        if (picture == null) {
            throw new IOException("the canvas has no picture yet");
        }
        int w = getWidth() > 0 ? Math.min(getWidth(), picture.getWidth()) : picture.getWidth();
        int h = getHeight() > 0 ? Math.min(getHeight(), picture.getHeight()) : picture.getHeight();
        Bitmap part = Bitmap.createBitmap(picture, 0, 0, w, h);
        File file = new File(path);
        if (file.getParentFile() != null) {
            file.getParentFile().mkdirs();
        }
        try (OutputStream out = new FileOutputStream(file)) {
            part.compress(Bitmap.CompressFormat.PNG, 100, out);
        }
    }

    /** One pixel of the picture as #aarrggbb. */
    String pixel(int x, int y) {
        if (picture == null || x < 0 || y < 0 || x >= picture.getWidth() || y >= picture.getHeight()) {
            return "";
        }
        return String.format("#%08x", picture.getPixel(x, y));
    }
}
