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
import android.graphics.Typeface;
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
 *   T x y text              a text, x y its start (lines apart by LF)
 * For a drawing layer (0.1-dev22; the ooDialog renderer's GDI):
 *   Z s                     every number after it is in units of s pixels (lengths, widths, text sizes)
 *   N                       all of it transparent          M x y w h   that part transparent
 *   D n n ...               the dashes of a line: on, off, ... (none: solid)
 *   A x y w h start sweep mode   an arc of the oval, degrees clockwise from 3 o'clock;
 *                           mode 0 the arc, 1 the pie's outline, 2 the pie filled
 *   B bold italic mono      the text's face, each 1 or 0
 *   G LEFT|CENTER|RIGHT     where x is in the text      J 0|1|2   y is the baseline, the top, the bottom
 *   K #colour | -           the text's background, or none
 *   H x y sx sy w h name    a named picture's part (w or h 0: all of it), see image.put
 *   V dx dy l t r b         the part moves by dx dy; what leaves it is cut off
 *   Q x y #border           filled in the colour from x y out to the border colour
 */
final class CanvasView extends View {
    private Bitmap picture;
    private Canvas onPicture;
    private final Paint paint = new Paint(Paint.ANTI_ALIAS_FLAG);
    private final Paint blit = new Paint(Paint.FILTER_BITMAP_FLAG);
    private int background = Color.WHITE;
    private float scale = 1;
    private Paint.Align align = Paint.Align.LEFT;
    private int vertical = 0;
    private int textBack = 0;
    private boolean hasTextBack = false;
    /** Pictures by name, for every canvas (image.put). */
    static final java.util.Map<String, Bitmap> images = new java.util.concurrent.ConcurrentHashMap<>();   // (a game's surface reads it on its own thread)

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
        int saved = onPicture.save();
        onPicture.scale(scale, scale);
        try {
        for (int i = from; i < fields.length; i++) {
            String command = fields[i];
            if (command.isEmpty()) {
                continue;
            }
            char what = command.charAt(0);
            String rest = command.length() > 2 ? command.substring(2) : "";
            if (what == 'T') {
                String[] p = rest.split(" ", 3);
                text(n(p, 0), n(p, 1), p.length > 2 ? p[2] : "");
                continue;
            }
            if (what == 'H') {
                String[] p = rest.split(" ", 7);
                Bitmap image = p.length > 6 ? images.get(p[6]) : null;
                if (image != null) {
                    int sx = (int) n(p, 2), sy = (int) n(p, 3);
                    int w = (int) n(p, 4), h = (int) n(p, 5);
                    if (w <= 0) { w = image.getWidth(); }
                    if (h <= 0) { h = image.getHeight(); }
                    w = Math.min(w, image.getWidth() - sx);
                    h = Math.min(h, image.getHeight() - sy);
                    if (w > 0 && h > 0) {
                        onPicture.drawBitmap(image, new android.graphics.Rect(sx, sy, sx + w, sy + h),
                                new RectF(n(p, 0), n(p, 1), n(p, 0) + w, n(p, 1) + h), blit);
                    }
                }
                continue;
            }
            if (what == 'Y') {         // a picture in a box of that size from 0,0: C in its middle, S stretched to it
                String[] p = rest.split(" ", 4);
                Bitmap image = p.length > 3 ? images.get(p[3]) : null;
                if (image != null) {
                    float w = n(p, 1), h = n(p, 2);
                    float left = p[0].equals("S") ? 0 : (w - image.getWidth()) / 2;
                    float top = p[0].equals("S") ? 0 : (h - image.getHeight()) / 2;
                    onPicture.drawBitmap(image, null, new RectF(left, top, w - left, h - top), blit);
                }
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
                case 'Z':
                    onPicture.restoreToCount(saved);
                    scale = Math.max(0.01f, n(p, 0));
                    saved = onPicture.save();
                    onPicture.scale(scale, scale);
                    break;
                case 'N':
                    background = 0;
                    onPicture.drawColor(0, android.graphics.PorterDuff.Mode.CLEAR);
                    break;
                case 'M': {
                    Paint clear = new Paint();
                    clear.setXfermode(new android.graphics.PorterDuffXfermode(android.graphics.PorterDuff.Mode.CLEAR));
                    onPicture.drawRect(n(p, 0), n(p, 1), n(p, 0) + n(p, 2), n(p, 1) + n(p, 3), clear);
                    break;
                }
                case 'D': {
                    if (p.length < 2) {
                        paint.setPathEffect(null);
                    } else {
                        float[] runs = new float[p.length - p.length % 2];
                        for (int k = 0; k < runs.length; k++) {
                            runs[k] = Math.max(0.1f, n(p, k));
                        }
                        paint.setPathEffect(new android.graphics.DashPathEffect(runs, 0));
                    }
                    break;
                }
                case 'A': {
                    int mode = (int) n(p, 6);
                    paint.setStyle(mode == 2 ? Paint.Style.FILL : Paint.Style.STROKE);
                    onPicture.drawArc(new RectF(n(p, 0), n(p, 1), n(p, 0) + n(p, 2), n(p, 1) + n(p, 3)),
                            n(p, 4), n(p, 5), mode != 0, paint);
                    break;
                }
                case 'B':
                    paint.setTypeface(Typeface.create(n(p, 2) != 0 ? Typeface.MONOSPACE : Typeface.DEFAULT,
                            (n(p, 0) != 0 ? Typeface.BOLD : 0) | (n(p, 1) != 0 ? Typeface.ITALIC : 0)));
                    break;
                case 'G':
                    align = p.length > 0 && p[0].equals("CENTER") ? Paint.Align.CENTER
                            : p.length > 0 && p[0].equals("RIGHT") ? Paint.Align.RIGHT : Paint.Align.LEFT;
                    break;
                case 'J': vertical = (int) n(p, 0); break;
                case 'K':
                    hasTextBack = p.length > 0 && !p[0].equals("-");
                    if (hasTextBack) {
                        textBack = Color.parseColor(p[0]);
                    }
                    break;
                case 'V': scroll(p); break;
                case 'Q': flood(Math.round(n(p, 0) * scale), Math.round(n(p, 1) * scale), Color.parseColor(p[2])); break;
                default:
                    throw new IllegalArgumentException("the canvas has no command " + what);
            }
        }
        } finally {
            onPicture.restoreToCount(saved);
        }
        invalidate();
    }

    /** A text of one or more lines at x y, by the alignment, the vertical rule and the background set. */
    private void text(float x, float y, String text) {
        Paint.FontMetrics m = paint.getFontMetrics();
        float line = m.descent - m.ascent;
        Paint.Style was = paint.getStyle();
        android.graphics.PathEffect dashes = paint.getPathEffect();
        paint.setPathEffect(null);
        paint.setStyle(Paint.Style.FILL);
        paint.setTextAlign(align);
        String[] lines = text.split("\n", -1);
        for (int i = 0; i < lines.length; i++) {
            float top = vertical == 1 ? y + i * line : vertical == 2 ? y + i * line - line : y + i * line + m.ascent;
            if (hasTextBack) {
                float w = paint.measureText(lines[i]);
                float left = align == Paint.Align.CENTER ? x - w / 2 : align == Paint.Align.RIGHT ? x - w : x;
                int colour = paint.getColor();
                paint.setColor(textBack);
                onPicture.drawRect(left, top, left + w, top + line, paint);
                paint.setColor(colour);
            }
            onPicture.drawText(lines[i], x, top - m.ascent, paint);
        }
        paint.setTextAlign(Paint.Align.LEFT);
        paint.setStyle(was);
        paint.setPathEffect(dashes);
    }

    /** ScrollWindow: the part (all of it without one) moves by dx dy; what it leaves is transparent. */
    private void scroll(String[] p) {
        int dx = Math.round(n(p, 0) * scale), dy = Math.round(n(p, 1) * scale);
        int l = 0, t = 0, r = picture.getWidth(), b = picture.getHeight();
        if (p.length > 5) {
            l = Math.max(0, Math.round(n(p, 2) * scale)); t = Math.max(0, Math.round(n(p, 3) * scale));
            r = Math.min(r, Math.round(n(p, 4) * scale)); b = Math.min(b, Math.round(n(p, 5) * scale));
        }
        int w = r - l, h = b - t;
        if (w <= 0 || h <= 0) {
            return;
        }
        Bitmap part = Bitmap.createBitmap(picture, l, t, w, h);
        Canvas raw = new Canvas(picture);
        raw.clipRect(l, t, r, b);
        raw.drawColor(0, android.graphics.PorterDuff.Mode.CLEAR);
        raw.drawBitmap(part, l + dx, t + dy, null);
        part.recycle();
    }

    /** FloodFill: from x y (pixels) out to the border colour, in the paint's colour. */
    private void flood(int x0, int y0, int border) {
        int w = picture.getWidth(), h = picture.getHeight();
        if (x0 < 0 || y0 < 0 || x0 >= w || y0 >= h) {
            return;
        }
        int[] px = new int[w * h];
        picture.getPixels(px, 0, w, 0, 0, w, h);
        int fill = paint.getColor() | 0xFF000000;
        boolean[] seen = new boolean[w * h];
        int[] stack = new int[w * h];
        int top = 0;
        stack[top++] = x0 + y0 * w;
        seen[x0 + y0 * w] = true;
        while (top > 0) {
            int at = stack[--top];
            int c = px[at];
            if ((c >>> 24) > 40 && Math.abs(Color.red(c) - Color.red(border)) + Math.abs(Color.green(c) - Color.green(border))
                    + Math.abs(Color.blue(c) - Color.blue(border)) < 150) {
                continue;
            }
            px[at] = fill;
            int x = at % w;
            if (x > 0 && !seen[at - 1]) { seen[at - 1] = true; stack[top++] = at - 1; }
            if (x < w - 1 && !seen[at + 1]) { seen[at + 1] = true; stack[top++] = at + 1; }
            if (at >= w && !seen[at - w]) { seen[at - w] = true; stack[top++] = at - w; }
            if (at < w * (h - 1) && !seen[at + w]) { seen[at + w] = true; stack[top++] = at + w; }
        }
        picture.setPixels(px, 0, w, 0, 0, w, h);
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
