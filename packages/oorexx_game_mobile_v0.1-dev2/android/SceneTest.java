/* SceneTest.java -- GameScene on any Java: where a sprite is between two ticks.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).  CPL 1.0. */
package com.rasenfalcon.oorexx;
import java.util.ArrayList;
public final class SceneTest {
    static int passed, failed;
    static void is(String what, Object got, Object wanted) {
        if (got.equals(wanted)) { passed++; } else { failed++; System.out.println("FAIL " + what + ": got <" + got + "> wanted <" + wanted + ">"); }
    }
    public static void main(String[] a) {
        GameScene g = new GameScene();
        ArrayList<GameScene.Sprite> s = new ArrayList<>();
        float[] v = new float[3];
        g.frame(50, "Z 360 600 #102030|S 1 2 R #ff0000|J 1 0.00 0.00 10 10 0|S 2 1 T 22 RIGHT #80ffffff Lives 3 left|J 2 350.00 8.00 0 22 0".split("\\|"), 0, 0);
        is("still", g.settle(1000, s, v), false);
        is("depth first", s.get(0).id, 2);
        is("a text keeps its blanks", s.get(0).name, "Lives 3 left");
        is("its colour", s.get(0).colour, 0x80ffffff);
        g.frame(50, new String[] {"P 1 100.00 0.00 10 10 0"}, 0, 100000);
        is("on its way", g.settle(125000, s, v), true);
        is("half the tick, half the way", s.get(1).now[0], 50f);
        g.frame(50, new String[] {"P 1 100.00 40.00 10 10 0"}, 0, 125000);
        g.settle(125000, s, v); is("an early tick starts where it is seen: no jump", s.get(1).now[0], 50f);
        is("arrived", g.settle(175000, s, v), false); is("at its place", s.get(1).now[0] + " " + s.get(1).now[1], "100.0 40.0");
        g.frame(50, new String[] {"J 1 5.00 5.00 10 10 350"}, 0, 200000);
        g.settle(200000, s, v); is("a jump is not seen on the way", s.get(1).now[0], 5f);
        g.frame(50, new String[] {"P 1 5.00 5.00 10 10 10"}, 0, 200000);
        g.settle(225000, s, v); is("350 to 10 degrees goes through 0", s.get(1).now[4], 0f);
        g.frame(50, new String[] {"C 10 0 1", "V 2 0"}, 0, 300000); g.settle(300000, s, v);
        is("camera", v[0], 10f); is("hidden", s.size(), 1);
        g.frame(50, new String[] {"C 20 0 1", "D 1"}, 0, 300000); g.settle(325000, s, v);
        is("the camera moves too", v[0], 15f); is("gone", s.size(), 0);
        boolean refused = false;
        try { g.frame(50, new String[] {"X 1"}, 0, 0); } catch (IllegalArgumentException e) { refused = true; }
        is("an unknown command is an error", refused, true);
        System.out.println("SCENETEST " + passed + " passed, " + failed + " failed");
        System.exit(failed);
    }
}
