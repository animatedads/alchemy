/*----------------------------------------------------------------------------*/
/* Copyright (c) 2027 Tom Dyer, Rasen Falcon, Alchemy project.                */
/* Made available under the Common Public License v1.0.                       */
/* Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                        */
/*----------------------------------------------------------------------------*/
package com.rasenfalcon.oorexx;

import android.app.Activity;
import android.content.Context;
import android.content.pm.PackageManager;
import android.database.Cursor;
import android.location.Location;
import android.location.LocationListener;
import android.location.LocationManager;
import android.os.Build;
import android.os.Bundle;
import android.os.Environment;
import android.os.Handler;
import android.os.Looper;
import android.provider.ContactsContract;
import java.io.File;
import java.util.List;

/**
 * What access.cls asks of Android: facts about permissions, the question to the person, the
 * contacts, the place, the shared folders.  No policy: what a program may do without a
 * permission, and what it is told, is decided in access.cls.
 */
final class DeviceAccess {
    private static final String FS = "\u001f";
    private final Activity activity;
    private final Handler ui = new Handler(Looper.getMainLooper());

    DeviceAccess(Activity activity) { this.activity = activity; }

    /** "granted declared rationale", each 1 or 0. */
    String check(String permission) {
        boolean granted = activity.checkSelfPermission(permission) == PackageManager.PERMISSION_GRANTED;
        boolean declared = false;
        try {
            String[] all = activity.getPackageManager().getPackageInfo(activity.getPackageName(),
                    PackageManager.GET_PERMISSIONS).requestedPermissions;
            if (all != null) {
                for (String one : all) {
                    declared |= one.equals(permission);
                }
            }
        } catch (PackageManager.NameNotFoundException e) {
            // this app itself: it is there
        }
        return (granted ? "1 " : "0 ") + (declared ? "1 " : "0 ")
                + (activity.shouldShowRequestPermissionRationale(permission) ? "1" : "0");
    }

    /** All-files access: 1, 0, or - where Android has no such thing (before Android 11). */
    static String allFiles() {
        return Build.VERSION.SDK_INT < 30 ? "-" : Environment.isExternalStorageManager() ? "1" : "0";
    }

    /** Is the device's own switch for locations on: 1, 0, or - for a device without any. */
    String locationOn() {
        LocationManager manager = (LocationManager) activity.getSystemService(Context.LOCATION_SERVICE);
        if (manager == null || manager.getAllProviders().isEmpty()) {
            return "-";
        }
        return manager.isLocationEnabled() ? "1" : "0";
    }

    /** The shared folders, a line each: the phone's own first, then each card or stick. */
    String folders() {
        StringBuilder out = new StringBuilder(Environment.getExternalStorageDirectory().getPath());
        for (File own : activity.getExternalFilesDirs(null)) {
            if (own == null) {
                continue;
            }
            int at = own.getPath().indexOf("/Android/data/");
            String top = at > 0 ? own.getPath().substring(0, at) : own.getPath();
            if (!("\n" + out + "\n").contains("\n" + top + "\n")) {
                out.append('\n').append(top);
            }
        }
        return out.toString();
    }

    private static String clean(String text) {
        return text == null ? "" : text.replaceAll("[\\t\\n\\r\\u001c-\\u001f]", " ").trim();
    }

    /** The event "contacts" of the root: token, "+", then a line for each: name, p:number ..., e:address ... apart by tabs; or "-" and why not. */
    void contacts(final String token, final String words, final int most) {
        new Thread(new Runnable() {
            @Override public void run() {
                StringBuilder out = new StringBuilder("+");
                try {
                    int count = 0;
                    String where = words.isEmpty() ? null : ContactsContract.Contacts.DISPLAY_NAME_PRIMARY + " LIKE ? ESCAPE '\\'";
                    String[] with = words.isEmpty() ? null : new String[] {"%" + words.replace("\\", "\\\\").replace("%", "\\%").replace("_", "\\_") + "%"};
                    try (Cursor people = activity.getContentResolver().query(ContactsContract.Contacts.CONTENT_URI,
                            new String[] {ContactsContract.Contacts._ID, ContactsContract.Contacts.DISPLAY_NAME_PRIMARY},
                            where, with, ContactsContract.Contacts.DISPLAY_NAME_PRIMARY)) {
                        while (people != null && count < most && people.moveToNext()) {
                            out.append('\n').append(clean(people.getString(1)));
                            try (Cursor data = activity.getContentResolver().query(ContactsContract.Data.CONTENT_URI,
                                    new String[] {ContactsContract.Data.MIMETYPE, ContactsContract.Data.DATA1},
                                    ContactsContract.Data.CONTACT_ID + " = ? AND " + ContactsContract.Data.MIMETYPE + " IN (?, ?)",
                                    new String[] {people.getString(0), ContactsContract.CommonDataKinds.Phone.CONTENT_ITEM_TYPE,
                                        ContactsContract.CommonDataKinds.Email.CONTENT_ITEM_TYPE}, null)) {
                                while (data != null && data.moveToNext()) {
                                    out.append(data.getString(0).equals(ContactsContract.CommonDataKinds.Phone.CONTENT_ITEM_TYPE)
                                            ? "\tp:" : "\te:").append(clean(data.getString(1)));
                                }
                            }
                            count++;
                        }
                    }
                } catch (RuntimeException e) {
                    out = new StringBuilder("-" + clean(e.toString()));
                }
                RexxHost.postNativeEvent("0" + FS + "contacts" + FS + token + " " + out);
            }
        }, "contacts").start();
    }

    /**
     * The event "location" of the root: token, then "+ latitude longitude accuracy(m) age(ms) provider",
     * the first that comes; after the wait the newest one Android still knows, with "~" in place
     * of "+"; or "-" and why not.
     */
    void location(final String token, int wait) {
        final LocationManager manager = (LocationManager) activity.getSystemService(Context.LOCATION_SERVICE);
        final boolean[] done = new boolean[1];
        final LocationListener[] self = new LocationListener[1];
        final Runnable late = new Runnable() {
            @Override public void run() {
                if (done[0]) {
                    return;
                }
                done[0] = true;
                manager.removeUpdates(self[0]);
                Location best = null;
                for (String name : manager.getAllProviders()) {
                    try {
                        Location one = manager.getLastKnownLocation(name);
                        if (one != null && (best == null || one.getTime() > best.getTime())) {
                            best = one;
                        }
                    } catch (RuntimeException e) {
                        // a provider this permission does not reach
                    }
                }
                tell(token, best == null ? "-no place was found in the time given" : "~" + told(best));
            }
        };
        self[0] = new LocationListener() {
            @Override public void onLocationChanged(Location place) {
                if (!done[0]) {
                    done[0] = true;
                    ui.removeCallbacks(late);
                    manager.removeUpdates(this);
                    tell(token, "+" + told(place));
                }
            }
            @Override public void onStatusChanged(String provider, int status, Bundle extras) { }
            @Override public void onProviderEnabled(String provider) { }
            @Override public void onProviderDisabled(String provider) { }
        };
        int asked = 0;
        String why = "no source of places is switched on";
        List<String> names = manager.getProviders(true);
        for (String name : names) {
            if (name.equals(LocationManager.PASSIVE_PROVIDER)) {
                continue;
            }
            try {
                manager.requestLocationUpdates(name, 0L, 0f, self[0], Looper.getMainLooper());
                asked++;
            } catch (RuntimeException e) {
                why = clean(e.toString());           // (GPS with only the coarse permission, before Android 12)
            }
        }
        if (asked == 0) {
            done[0] = true;
            tell(token, "-" + why);
            return;
        }
        ui.postDelayed(late, wait);
    }

    private static String told(Location p) {
        long age = (android.os.SystemClock.elapsedRealtimeNanos() - p.getElapsedRealtimeNanos()) / 1000000L;
        return " " + p.getLatitude() + " " + p.getLongitude() + " " + (p.hasAccuracy() ? Math.round(p.getAccuracy()) : -1)
                + " " + Math.max(0, age) + " " + p.getProvider();
    }

    private static void tell(String token, String answer) {
        RexxHost.postNativeEvent("0" + FS + "location" + FS + token + " " + answer);
    }
}
