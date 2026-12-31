/*
 * Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.
 * Made available under the Common Public License v1.0.
 * Architecture: Tom Dyer.  Coding: Claude (Fable 5.2).
 */
package com.rasenfalcon.oorexx;

import android.content.Context;
import android.content.res.AssetManager;
import android.os.Build;
import java.io.File;
import java.io.FileOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;

/**
 * Unpacks assets/rexx into the app's files folder (class files, programs and
 * the image's source classes), then builds the startup image there, on this
 * device, with the image builder that ships in the native library folder.
 * An image is never carried from one processor type to another.  Done again
 * when the app's version changes.
 */
final class Assets {
    private Assets() { }

    static String unpack(Context context, long version) throws IOException {
        File home = new File(context.getFilesDir(), "rexx");
        File stamp = new File(home, ".version");
        File image = new File(home, "rexx.img");
        String want = Long.toString(version);
        if (stamp.exists() && image.exists() && want.equals(readAll(stamp))) {
            return home.getPath();
        }
        AssetManager assets = context.getAssets();
        home.mkdirs();
        stamp.delete();
        image.delete();
        copyTree(assets, "rexx", home);
        buildImage(context, home, image);
        try (OutputStream out = new FileOutputStream(stamp)) {
            out.write(want.getBytes("UTF-8"));
        }
        return home.getPath();
    }

    /**
     * Runs librexximage.so (ooRexx's rexximage program under a name Android
     * unpacks) in the files folder, where CoreClasses.orx and its companions
     * are.  The native library folder is the one place an app may run a
     * program of its own from.
     */
    private static void buildImage(Context context, File home, File image) throws IOException {
        String libs = context.getApplicationInfo().nativeLibraryDir;
        File builder = new File(libs, "librexximage.so");
        if (!builder.exists()) {
            throw new IOException("the image builder is not unpacked: " + builder);
        }
        ProcessBuilder pb = new ProcessBuilder(builder.getPath(), image.getPath());
        pb.directory(home);
        pb.environment().put("LD_LIBRARY_PATH", libs);
        pb.redirectErrorStream(true);
        Process process = pb.start();
        StringBuilder said = new StringBuilder();
        try (InputStream in = process.getInputStream()) {
            byte[] buffer = new byte[4096];
            int n;
            while ((n = in.read(buffer)) > 0 && said.length() < 4000) {
                said.append(new String(buffer, 0, n, "UTF-8"));
            }
        }
        int rc;
        try {
            rc = process.waitFor();
        } catch (InterruptedException e) {
            throw new IOException("interrupted while building the image");
        }
        if (rc != 0 || !image.exists() || image.length() < 100000) {
            throw new IOException("the image builder ended with " + rc + " (" + Build.SUPPORTED_ABIS[0] + "): " + said);
        }
    }

    /**
     * A folder of the assets and the folders in it (the Rexx Parser has one,
     * parser/, beside parser.cls).  A name with nothing listed under it is a file.
     */
    private static void copyTree(AssetManager assets, String from, File to) throws IOException {
        to.mkdirs();
        for (String name : assets.list(from)) {
            String[] inside = assets.list(from + "/" + name);
            if (inside != null && inside.length > 0) {
                copyTree(assets, from + "/" + name, new File(to, name));
            } else {
                copy(assets, from + "/" + name, new File(to, name));
            }
        }
    }

    private static void copy(AssetManager assets, String from, File to) throws IOException {
        try (InputStream in = assets.open(from); OutputStream out = new FileOutputStream(to)) {
            byte[] buffer = new byte[65536];
            int n;
            while ((n = in.read(buffer)) > 0) {
                out.write(buffer, 0, n);
            }
        }
    }

    private static String readAll(File file) throws IOException {
        try (InputStream in = new java.io.FileInputStream(file)) {
            byte[] buffer = new byte[64];
            int n = in.read(buffer);
            return n <= 0 ? "" : new String(buffer, 0, n, "UTF-8");
        }
    }
}
