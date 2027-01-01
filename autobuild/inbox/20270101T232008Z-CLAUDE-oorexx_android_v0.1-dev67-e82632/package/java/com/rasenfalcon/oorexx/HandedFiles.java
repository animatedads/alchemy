/*
 * Copyright (c) 2027 Tom Dyer, Rasen Falcon, Alchemy project.
 * Made available under the Common Public License v1.0.
 * Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).
 */
package com.rasenfalcon.oorexx;

import android.content.ContentProvider;
import android.content.ContentValues;
import android.content.Context;
import android.database.Cursor;
import android.database.MatrixCursor;
import android.net.Uri;
import android.os.ParcelFileDescriptor;
import android.provider.OpenableColumns;
import android.webkit.MimeTypeMap;
import java.io.File;
import java.io.FileInputStream;
import java.io.FileNotFoundException;
import java.io.FileOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;
import java.util.UUID;

/**
 * A file of a program handed to another app (operation file.hand; .Intent's attach).  What is handed
 * over is a copy, made at that moment, under a name nobody can guess: content://PACKAGE.handed/KEY/NAME.
 * The provider is not exported: another app can read that one copy, and only if an intent
 * gave it the right.  Nobody can write, list or delete through it.  Copies go after a day.
 */
public final class HandedFiles extends ContentProvider {
    private static final long KEPT = 24L * 60 * 60 * 1000;

    private static File root(Context context) { return new File(context.getCacheDir(), "handed"); }

    static String authority(Context context) { return context.getPackageName() + ".handed"; }

    /** The copy's URI, its type as Android knows it by the name, and its size; apart by tabs. */
    static String hand(Context context, String path) {
        File from = new File(path);
        if (!from.isFile() || !from.canRead()) {
            throw new IllegalArgumentException("the file " + path + " cannot be read");
        }
        File root = root(context);
        File[] old = root.listFiles();
        if (old != null) {
            for (File dir : old) {
                if (System.currentTimeMillis() - dir.lastModified() > KEPT) {
                    File[] inside = dir.listFiles();
                    if (inside != null) {
                        for (File one : inside) { one.delete(); }
                    }
                    dir.delete();
                }
            }
        }
        String key = UUID.randomUUID().toString();
        File dir = new File(root, key);
        dir.mkdirs();
        File copy = new File(dir, from.getName());
        try (InputStream in = new FileInputStream(from); OutputStream out = new FileOutputStream(copy)) {
            byte[] buffer = new byte[65536];
            int n;
            while ((n = in.read(buffer)) > 0) {
                out.write(buffer, 0, n);
            }
        } catch (IOException e) {
            copy.delete();
            throw new IllegalArgumentException("the file " + path + " could not be copied: " + e.getMessage());
        }
        Uri uri = new Uri.Builder().scheme("content").authority(authority(context)).appendPath(key).appendPath(copy.getName()).build();
        return uri + "\t" + typeOf(copy.getName()) + "\t" + copy.length();
    }

    private static String typeOf(String name) {
        int dot = name.lastIndexOf('.');
        String type = dot < 0 ? null : MimeTypeMap.getSingleton().getMimeTypeFromExtension(name.substring(dot + 1).toLowerCase(java.util.Locale.ROOT));
        return type == null ? "application/octet-stream" : type;
    }

    private File find(Uri uri) throws FileNotFoundException {
        java.util.List<String> parts = uri.getPathSegments();
        if (parts.size() != 2 || !parts.get(0).matches("[0-9a-f-]{36}") || parts.get(1).contains("/") || parts.get(1).equals("..")) {
            throw new FileNotFoundException("no such file");
        }
        File file = new File(new File(root(getContext()), parts.get(0)), parts.get(1));
        if (!file.isFile()) {
            throw new FileNotFoundException("no such file (it is kept for a day)");
        }
        return file;
    }

    @Override public boolean onCreate() { return true; }

    @Override public String getType(Uri uri) { return uri.getLastPathSegment() == null ? null : typeOf(uri.getLastPathSegment()); }

    @Override public ParcelFileDescriptor openFile(Uri uri, String mode) throws FileNotFoundException {
        if (!"r".equals(mode)) {
            throw new FileNotFoundException("it can only be read");
        }
        return ParcelFileDescriptor.open(find(uri), ParcelFileDescriptor.MODE_READ_ONLY);
    }

    @Override public Cursor query(Uri uri, String[] wanted, String where, String[] with, String order) {
        File file;
        try {
            file = find(uri);
        } catch (FileNotFoundException e) {
            return null;
        }
        String[] columns = wanted == null ? new String[] {OpenableColumns.DISPLAY_NAME, OpenableColumns.SIZE} : wanted;
        Object[] row = new Object[columns.length];
        for (int i = 0; i < columns.length; i++) {
            row[i] = OpenableColumns.DISPLAY_NAME.equals(columns[i]) ? file.getName()
                    : OpenableColumns.SIZE.equals(columns[i]) ? (Object) file.length() : null;
        }
        MatrixCursor answer = new MatrixCursor(columns, 1);
        answer.addRow(row);
        return answer;
    }

    @Override public Uri insert(Uri uri, ContentValues values) { throw new UnsupportedOperationException("it can only be read"); }
    @Override public int update(Uri uri, ContentValues values, String where, String[] with) { throw new UnsupportedOperationException("it can only be read"); }
    @Override public int delete(Uri uri, String where, String[] with) { throw new UnsupportedOperationException("it can only be read"); }
}
