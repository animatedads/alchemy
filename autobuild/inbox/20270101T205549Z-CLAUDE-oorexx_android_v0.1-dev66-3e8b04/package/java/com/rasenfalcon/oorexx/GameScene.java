/*
 * Copyright (c) 2027 Tom Dyer, Rasen Falcon, Alchemy project.
 * Made available under the Common Public License v1.0.
 * Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).
 */
package com.rasenfalcon.oorexx;

import java.util.ArrayList;
import java.util.Collections;
import java.util.Comparator;
import java.util.HashMap;

/**
 * The sprites of one game surface and where each is at a moment: nothing of Android's here, so
 * that it is tested on any Java (android/SceneTest.java).  A frame from Rexx says what changed in
 * a tick; each sprite moves from where it is seen to its new place over the length of that tick.
 * No rules of any game: it keeps, and it interpolates.
 */
final class GameScene {
    static final class Sprite {
        int id;
        double z;
        char kind;                         // R rectangle, E oval, I picture, T text
        int colour = 0xFF000000;
        String name = "";                  // a picture's name, a text's words
        String align = "LEFT";
        float size = 16;
        int sx, sy, sw, sh;
        boolean visible = true;
        final float[] from = new float[5]; // x y width height angle
        final float[] to = new float[5];
        final float[] now = new float[5];
        long start, length;                // microseconds
        boolean placed;
    }

    float width = 1, height = 1;
    int background = 0xFF000000;
    private final HashMap<Integer, Sprite> byId = new HashMap<>();
    private final ArrayList<Sprite> ordered = new ArrayList<>();
    private boolean unordered;
    private final Sprite camera = new Sprite();

    GameScene() {
        camera.to[2] = camera.from[2] = 1;
    }

    static int colour(String text) {
        if (text.length() != 7 && text.length() != 9 || text.charAt(0) != '#') {
            throw new IllegalArgumentException("not a colour: " + text);
        }
        long value = Long.parseLong(text.substring(1), 16);
        return (int) (text.length() == 7 ? value | 0xFF000000L : value);
    }

    private Sprite find(String id) {
        Sprite s = byId.get(Integer.valueOf(id));
        if (s == null) {
            throw new IllegalArgumentException("no sprite " + id);
        }
        return s;
    }

    /** The commands from FROM on; the tick lasts MS milliseconds from NOW (microseconds). */
    synchronized void frame(int ms, String[] commands, int from, long now) {
        for (int i = from; i < commands.length; i++) {
            String c = commands[i];
            if (c.isEmpty()) {
                continue;
            }
            switch (c.charAt(0)) {
                case 'P': case 'J': {
                    String[] p = c.split(" ");
                    Sprite s = find(p[1]);
                    float[] place = new float[5];
                    for (int k = 0; k < 5; k++) {
                        place[k] = Float.parseFloat(p[k + 2]);
                    }
                    go(s, place, c.charAt(0) == 'J' || !s.placed, ms, now);
                    break;
                }
                case 'S':
                    shape(c);
                    break;
                case 'V': {
                    String[] p = c.split(" ");
                    find(p[1]).visible = p[2].equals("1");
                    break;
                }
                case 'D': {
                    Sprite s = byId.remove(Integer.valueOf(c.substring(2)));
                    if (s != null) {
                        ordered.remove(s);
                    }
                    break;
                }
                case 'C': {
                    String[] p = c.split(" ");
                    go(camera, new float[] {Float.parseFloat(p[1]), Float.parseFloat(p[2]), Float.parseFloat(p[3]), 0, 0},
                            !camera.placed, ms, now);
                    break;
                }
                case 'Z': {
                    String[] p = c.split(" ");
                    width = Float.parseFloat(p[1]);
                    height = Float.parseFloat(p[2]);
                    background = colour(p[3]);
                    break;
                }
                default:
                    throw new IllegalArgumentException("a game surface has no command " + c.charAt(0));
            }
        }
    }

    private void go(Sprite s, float[] place, boolean atOnce, int ms, long now) {
        at(s, now);
        for (int k = 0; k < 5; k++) {
            s.from[k] = atOnce ? place[k] : s.now[k];
            s.to[k] = place[k];
        }
        if (!atOnce) {                     // a turn goes the short way round
            float turn = (s.to[4] - s.from[4]) % 360;
            if (turn > 180) { turn -= 360; } else if (turn < -180) { turn += 360; }
            s.from[4] = s.to[4] - turn;
        }
        s.start = now;
        s.length = atOnce ? 0 : ms * 1000L;
        s.placed = true;
    }

    private void shape(String c) {
        String[] p = c.split(" ", 5);      // S id z kind look
        int id = Integer.parseInt(p[1]);
        Sprite s = byId.get(id);
        if (s == null) {
            s = new Sprite();
            s.id = id;
            byId.put(id, s);
            ordered.add(s);
        }
        s.z = Double.parseDouble(p[2]);
        unordered = true;
        s.kind = p[3].charAt(0);
        switch (s.kind) {
            case 'R': case 'E':
                s.colour = colour(p[4]);
                break;
            case 'I': {
                String[] q = p[4].split(" ");
                s.name = q[0];
                s.sx = (int) Float.parseFloat(q[1]); s.sy = (int) Float.parseFloat(q[2]);
                s.sw = (int) Float.parseFloat(q[3]); s.sh = (int) Float.parseFloat(q[4]);
                break;
            }
            case 'T': {
                String[] q = p[4].split(" ", 4);
                s.size = Float.parseFloat(q[0]);
                s.align = q[1];
                s.colour = colour(q[2]);
                s.name = q.length > 3 ? q[3] : "";
                break;
            }
            default:
                throw new IllegalArgumentException("there is no sprite of the kind " + s.kind);
        }
    }

    /** s.now is where s is at NOW; answers whether it is still on its way. */
    private static boolean at(Sprite s, long now) {
        float part = s.length <= 0 ? 1 : Math.min(1f, Math.max(0f, (now - s.start) / (float) s.length));
        for (int k = 0; k < 5; k++) {
            s.now[k] = s.from[k] + (s.to[k] - s.from[k]) * part;
        }
        return part < 1;
    }

    /** Every sprite at its place for NOW, back to front; the camera's x, y and zoom into VIEW.
        Answers whether anything still moves (if not, the next picture would be the same). */
    synchronized boolean settle(long now, ArrayList<Sprite> into, float[] view) {
        if (unordered) {
            Collections.sort(ordered, new Comparator<Sprite>() {
                @Override public int compare(Sprite a, Sprite b) {
                    int c = Double.compare(a.z, b.z);
                    return c != 0 ? c : Integer.compare(a.id, b.id);
                }
            });
            unordered = false;
        }
        boolean moving = at(camera, now);
        view[0] = camera.now[0]; view[1] = camera.now[1]; view[2] = camera.now[2];
        into.clear();
        for (Sprite s : ordered) {
            moving |= at(s, now);
            if (s.visible && s.placed) {
                into.add(s);
            }
        }
        return moving;
    }
}
