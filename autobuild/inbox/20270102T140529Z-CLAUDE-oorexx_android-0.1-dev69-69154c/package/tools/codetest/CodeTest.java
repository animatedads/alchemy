/* CodeTest: how many pictures of one code CodeReader reads right, wrong, or not at all.  On any machine
   with Java:  javac -d OUT $(find zxing -name '*.java') java/com/rasenfalcon/oorexx/CodeReader.java tools/codetest/CodeTest.java
               java -cp OUT com.rasenfalcon.oorexx.CodeTest "TEXT" PICTURE ...      (pictures: mkcodes.py)
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                                */
package com.rasenfalcon.oorexx;
import com.google.zxing.Result;
import java.awt.image.BufferedImage;
public class CodeTest {
    public static void main(String[] a) throws Exception {
        int right = 0, wrong = 0, none = 0; long time = 0;
        CodeReader reader = new CodeReader("QR_CODE DATA_MATRIX CODE_128 CODE_39 CODE_93 EAN_13 EAN_8 UPC_A");
        for (int q = 1; q < a.length; q++) {
            BufferedImage i = javax.imageio.ImageIO.read(new java.io.File(a[q]));
            int w = i.getWidth(), h = i.getHeight(); int[] p = i.getRGB(0, 0, w, h, null, 0, w); byte[] b = new byte[w * h];
            for (int k = 0; k < b.length; k++) { int c = p[k]; b[k] = (byte) ((((c >> 16) & 255) + 2 * ((c >> 8) & 255) + (c & 255)) / 4); }
            long s = System.nanoTime(); Result r = reader.squares(b, w, h); if (r == null) r = reader.lines(b, w, h); time += System.nanoTime() - s;
            if (r == null) none++; else if (r.getText().equals(a[0])) right++; else { wrong++; System.out.println("WRONG " + r.getText() + " " + a[q]); }
        }
        System.out.println("right " + right + " wrong " + wrong + " none " + none + ", " + time / 1000000 / (a.length - 1) + " ms each");
    }
}
