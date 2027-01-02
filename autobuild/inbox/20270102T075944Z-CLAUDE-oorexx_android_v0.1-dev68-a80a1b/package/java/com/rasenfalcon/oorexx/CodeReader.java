/*
 * Copyright (c) 2027 Tom Dyer, Rasen Falcon, Alchemy project.
 * Made available under the Common Public License v1.0.
 * Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).
 * It calls the ZXing decoder (zxing/, Apache License 2.0), which is not changed.
 */
package com.rasenfalcon.oorexx;

import com.google.zxing.BarcodeFormat;
import com.google.zxing.Binarizer;
import com.google.zxing.BinaryBitmap;
import com.google.zxing.DecodeHintType;
import com.google.zxing.LuminanceSource;
import com.google.zxing.MultiFormatReader;
import com.google.zxing.PlanarYUVLuminanceSource;
import com.google.zxing.ReaderException;
import com.google.zxing.Result;
import com.google.zxing.common.BitArray;
import com.google.zxing.common.GlobalHistogramBinarizer;
import com.google.zxing.common.HybridBinarizer;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.EnumMap;
import java.util.List;
import java.util.Map;

/**
 * Codes in a picture of brightness, a byte a dot.  No Android in it, so it can be measured on any machine
 * (tools/codetest).  ZXing decodes; what is ours is how a row of dots is brought to it, for codes of lines:
 *
 *   - rows are taken along five slopes, for a label that is not held straight;
 *   - the limit between dark and bright is taken from what is near each dot, not from the whole row:
 *     a grey wall behind a white label misled it;
 *   - a row is stretched to double its width with values between, for thin lines.
 *
 * On 250 pictures of a CODE_128 tilted up to 20 degrees ZXing alone read 70, and this all 250.
 * The kinds with few safeguards (EAN, UPC, ITF, CODABAR) are looked for only when the strong ones found nothing:
 * an EAN number was seen where there was only a part of a CODE_128.
 */
final class CodeReader {
    private static final List<BarcodeFormat> SQUARE = Arrays.asList(BarcodeFormat.QR_CODE, BarcodeFormat.DATA_MATRIX, BarcodeFormat.AZTEC, BarcodeFormat.PDF_417);
    private static final List<BarcodeFormat> STRONG = Arrays.asList(BarcodeFormat.CODE_128, BarcodeFormat.CODE_39, BarcodeFormat.CODE_93);
    private static final double[] SLOPES = {0, 0.1, -0.1, 0.24, -0.24};
    private static final int ROWS = 240, WIDER = 2, NEAR = 48;
    private final MultiFormatReader square, strong, weak;

    /** Kinds by ZXing's names, apart by blanks; an unknown one is an IllegalArgumentException. */
    CodeReader(String kinds) {
        List<BarcodeFormat> a = new ArrayList<>(), b = new ArrayList<>(), c = new ArrayList<>();
        for (String one : kinds.trim().split("\\s+")) {
            BarcodeFormat kind = BarcodeFormat.valueOf(one);
            (SQUARE.contains(kind) ? a : STRONG.contains(kind) ? b : c).add(kind);
        }
        square = reader(a);
        strong = reader(b);
        weak = reader(c);
    }

    private static MultiFormatReader reader(List<BarcodeFormat> kinds) {
        if (kinds.isEmpty()) {
            return null;
        }
        Map<DecodeHintType, Object> hints = new EnumMap<>(DecodeHintType.class);
        hints.put(DecodeHintType.POSSIBLE_FORMATS, kinds);
        hints.put(DecodeHintType.TRY_HARDER, Boolean.TRUE);
        MultiFormatReader reader = new MultiFormatReader();
        reader.setHints(hints);
        return reader;
    }

    static boolean isSquare(Result result) { return SQUARE.contains(result.getBarcodeFormat()); }

    private static Result decode(MultiFormatReader reader, Binarizer dots) {
        try {
            return reader.decodeWithState(new BinaryBitmap(dots));
        } catch (ReaderException e) {
            return null;
        } catch (RuntimeException e) {
            return null;                 // (a picture the decoder trips over holds no code for us)
        } finally {
            reader.reset();
        }
    }

    /** Squares of dots: these are found however they are turned. */
    Result squares(byte[] bright, int w, int h) {
        return square == null ? null : decode(square, new HybridBinarizer(new PlanarYUVLuminanceSource(bright, w, h, 0, 0, w, h, false)));
    }

    /** Codes of lines that stand upright in the picture, or nearly. */
    Result lines(byte[] bright, int w, int h) {
        for (MultiFormatReader reader : new MultiFormatReader[] {strong, weak}) {
            if (reader != null) {
                for (double slope : SLOPES) {
                    Result result = decode(reader, new NearLimit(rows(bright, w, h, slope)));
                    if (result != null) {
                        return result;
                    }
                }
            }
        }
        return null;
    }

    /** The picture turned by a quarter, clockwise: w and h change places. */
    static byte[] quarter(byte[] bright, int w, int h) {
        byte[] out = new byte[w * h];
        for (int y = 0; y < h; y++) {
            int row = y * w;
            for (int x = 0; x < w; x++) {
                out[x * h + h - 1 - y] = bright[row + x];
            }
        }
        return out;
    }

    private static LuminanceSource rows(byte[] bright, int w, int h, double slope) {
        int wide = (w - 1) * WIDER + 1;
        byte[] out = new byte[wide * ROWS];
        int[] line = new int[w];
        for (int r = 0; r < ROWS; r++) {
            double start = (r + 0.5) * h / ROWS - slope * (w / 2);
            for (int x = 0; x < w; x++) {
                int y = (int) Math.floor(start + slope * x);
                line[x] = y < 0 || y >= h ? 128 : bright[y * w + x] & 255;
            }
            int at = r * wide;
            for (int x = 0; x < w - 1; x++) {
                for (int k = 0; k < WIDER; k++) {
                    out[at + x * WIDER + k] = (byte) (line[x] + (line[x + 1] - line[x]) * k / WIDER);
                }
            }
            out[at + wide - 1] = (byte) line[w - 1];
        }
        return new PlanarYUVLuminanceSource(out, wide, ROWS, 0, 0, wide, ROWS, false);
    }

    /** Dark or bright by the darkest and the brightest near each dot. */
    private static final class NearLimit extends GlobalHistogramBinarizer {
        private byte[] row = new byte[0];

        NearLimit(LuminanceSource source) { super(source); }

        @Override public Binarizer createBinarizer(LuminanceSource source) { return new NearLimit(source); }

        @Override public BitArray getBlackRow(int y, BitArray given) {
            LuminanceSource source = getLuminanceSource();
            int w = source.getWidth();
            BitArray black = given;
            if (black == null || black.getSize() < w) {
                black = new BitArray(w);
            } else {
                black.clear();
            }
            row = source.getRow(y, row);
            int piece = NEAR, n = (w + piece - 1) / piece;
            int[] low = new int[n], high = new int[n];
            for (int i = 0; i < n; i++) {
                int l = 255, h = 0;
                for (int x = i * piece; x < Math.min(w, (i + 1) * piece); x++) {
                    int v = row[x] & 255;
                    l = Math.min(l, v);
                    h = Math.max(h, v);
                }
                low[i] = l;
                high[i] = h;
            }
            for (int i = 0; i < n; i++) {
                int l = 255, h = 0;
                for (int q = Math.max(0, i - 2); q <= Math.min(n - 1, i + 2); q++) {
                    l = Math.min(l, low[q]);
                    h = Math.max(h, high[q]);
                }
                if (h - l < 40) {
                    continue;            // (nothing but wall here)
                }
                int limit = (l + h) / 2;
                for (int x = i * piece; x < Math.min(w, (i + 1) * piece); x++) {
                    if ((row[x] & 255) < limit) {
                        black.set(x);
                    }
                }
            }
            return black;
        }
    }
}
