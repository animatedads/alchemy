/*
 * Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.
 * Made available under the Common Public License v1.0.
 * Architecture: Tom Dyer.  Coding: Claude (Fable 5.2).
 */
package com.rasenfalcon.oorexx;

import android.app.Activity;
import android.content.ClipData;
import android.content.ClipboardManager;
import android.content.Context;
import android.graphics.Color;
import android.graphics.Paint;
import android.graphics.Typeface;
import android.os.Build;
import android.text.Editable;
import android.text.TextWatcher;
import android.util.DisplayMetrics;
import android.util.SparseArray;
import android.util.TypedValue;
import android.view.View;
import android.view.ViewGroup;
import android.widget.Button;
import android.widget.CheckBox;
import android.widget.CompoundButton;
import android.widget.EditText;
import android.widget.FrameLayout;
import android.widget.TextView;
import android.widget.Toast;

/**
 * The device and its native views for android.cls (the .Android class).
 * A fixed set of operations by name, not a bridge to Java: a batch of them
 * arrives as one string and is done in one go on the main thread, and one
 * answer an operation goes back.  Kept thin on purpose: what can be decided
 * in Rexx is decided there, where it can be tested without a phone.
 *
 * A record is an operation's name and its fields, 1F between; records are 1E
 * apart.  A 1D in a field stands for a 1F.  An answer that starts with 01 is
 * that operation's error.
 */
final class NativeViews {
    /** Told when the first view of a program appears. */
    interface Host {
        void nativeViewsAppeared();
    }

    private static final char FS = '\u001f', RS = '\u001e', GS = '\u001d', BAD = '\u0001';
    private final Activity activity;
    private final FrameLayout root;
    private final Host host;
    private final SparseArray<View> views = new SparseArray<>();

    NativeViews(Activity activity, FrameLayout root, Host host) {
        this.activity = activity;
        this.root = root;
        this.host = host;
    }

    /** Main thread: does every operation of the batch, in order; the answers, 1E between. */
    String run(String batch) {
        StringBuilder answers = new StringBuilder();
        int from = 0;
        boolean first = true;
        while (true) {
            int at = batch.indexOf(RS, from);
            String record = at < 0 ? batch.substring(from) : batch.substring(from, at);
            if (!first) {
                answers.append(RS);
            }
            first = false;
            String answer;
            try {
                answer = operation(record.split(String.valueOf(FS), -1));
            } catch (RuntimeException e) {
                answer = BAD + String.valueOf(e.getMessage() == null ? e : e.getMessage());
            }
            answers.append(answer);
            if (at < 0) {
                break;
            }
            from = at + 1;
        }
        return answers.toString();
    }

    /** Main thread: every view goes (a program ended). */
    void clear() {
        root.removeAllViews();
        views.clear();
    }

    int count() {
        return views.size();
    }

    private static String field(String[] f, int i) {
        return i < f.length ? f[i].replace(GS, FS) : "";
    }

    private static int number(String[] f, int i) {
        String text = field(f, i).trim();
        if (text.isEmpty()) {
            return 0;
        }
        return (int) Math.round(Double.parseDouble(text));
    }

    private View view(String[] f) {
        View v = views.get(number(f, 1));
        if (v == null) {
            throw new IllegalArgumentException("there is no view " + field(f, 1));
        }
        return v;
    }

    private String operation(String[] f) {
        String op = f[0];
        switch (op) {
            case "device.info":
                return deviceInfo();
            case "device.toast":
                Toast.makeText(activity, field(f, 1), Toast.LENGTH_SHORT).show();
                return "";
            case "device.title":
                activity.setTitle(field(f, 1).isEmpty() ? "ooRexx" : field(f, 1));
                return "";
            case "clipboard.set": {
                ClipboardManager clipboard = (ClipboardManager) activity.getSystemService(Context.CLIPBOARD_SERVICE);
                clipboard.setPrimaryClip(ClipData.newPlainText("ooRexx", field(f, 1)));
                return "";
            }
            case "clipboard.get": {
                ClipboardManager clipboard = (ClipboardManager) activity.getSystemService(Context.CLIPBOARD_SERVICE);
                ClipData clip = clipboard.getPrimaryClip();
                if (clip == null || clip.getItemCount() == 0) {
                    return "";
                }
                CharSequence text = clip.getItemAt(0).coerceToText(activity);
                return text == null ? "" : text.toString();
            }
            case "text.measure": {
                Paint paint = new Paint();
                paint.setTextSize(TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_SP,
                        (float) Double.parseDouble(field(f, 1)), activity.getResources().getDisplayMetrics()));
                Paint.FontMetrics metrics = paint.getFontMetrics();
                return Math.round(paint.measureText(field(f, 2))) + " " + Math.round(metrics.descent - metrics.ascent);
            }
            case "root.clear":
                clear();
                return "";
            case "view.new":
                return create(number(f, 1), field(f, 2), number(f, 3));
            case "view.place": {
                View v = view(f);
                FrameLayout.LayoutParams where = new FrameLayout.LayoutParams(number(f, 4), number(f, 5));
                where.leftMargin = number(f, 2);
                where.topMargin = number(f, 3);
                v.setLayoutParams(where);
                return "";
            }
            case "view.text": {
                View v = view(f);
                if (!(v instanceof TextView)) {
                    throw new IllegalArgumentException("view " + field(f, 1) + " has no text");
                }
                ((TextView) v).setText(field(f, 2));
                return "";
            }
            case "view.get": {
                View v = view(f);
                String what = field(f, 2);
                if (what.equals("text")) {
                    return v instanceof TextView ? ((TextView) v).getText().toString() : "";
                }
                if (what.equals("checked")) {
                    return v instanceof CompoundButton && ((CompoundButton) v).isChecked() ? "1" : "0";
                }
                if (what.equals("size")) {
                    return v.getWidth() + " " + v.getHeight();
                }
                throw new IllegalArgumentException("view.get does not know " + what);
            }
            case "view.enable":
                view(f).setEnabled(truth(field(f, 2)));
                return "";
            case "view.show":
                view(f).setVisibility(truth(field(f, 2)) ? View.VISIBLE : View.GONE);
                return "";
            case "view.font": {
                View v = view(f);
                if (v instanceof TextView) {
                    TextView t = (TextView) v;
                    t.setTextSize(TypedValue.COMPLEX_UNIT_SP, (float) Double.parseDouble(field(f, 2)));
                    t.setTypeface(truth(field(f, 4)) ? Typeface.MONOSPACE : Typeface.DEFAULT,
                            truth(field(f, 3)) ? Typeface.BOLD : Typeface.NORMAL);
                }
                return "";
            }
            case "view.color": {
                View v = view(f);
                if (!field(f, 2).isEmpty() && v instanceof TextView) {
                    ((TextView) v).setTextColor(Color.parseColor(field(f, 2)));
                }
                if (!field(f, 3).isEmpty()) {
                    v.setBackgroundColor(Color.parseColor(field(f, 3)));
                }
                return "";
            }
            case "view.on":
                listen(number(f, 1), view(f), field(f, 2));
                return "";
            case "view.click":
                view(f).performClick();
                return "";
            case "view.remove": {
                View v = view(f);
                if (v.getParent() instanceof ViewGroup) {
                    ((ViewGroup) v.getParent()).removeView(v);
                }
                views.remove(number(f, 1));
                return "";
            }
            default:
                throw new IllegalArgumentException("unknown operation " + op);
        }
    }

    private static boolean truth(String text) {
        return text.equals("1") || text.equalsIgnoreCase("true");
    }

    private String create(int id, String kind, int parentId) {
        if (id <= 0 || views.get(id) != null) {
            throw new IllegalArgumentException("view id " + id + " is not free");
        }
        View v;
        switch (kind) {
            case "label":
                v = new TextView(activity);
                break;
            case "button":
                Button button = new Button(activity);
                button.setAllCaps(false);
                v = button;
                break;
            case "edit":
                EditText edit = new EditText(activity);
                edit.setSingleLine(true);
                v = edit;
                break;
            case "check":
                v = new CheckBox(activity);
                break;
            case "panel":
                v = new FrameLayout(activity);
                break;
            default:
                throw new IllegalArgumentException("there is no kind of view called " + kind);
        }
        ViewGroup parent = root;
        if (parentId != 0) {
            View p = views.get(parentId);
            if (!(p instanceof FrameLayout)) {
                throw new IllegalArgumentException("view " + parentId + " is not a panel");
            }
            parent = (ViewGroup) p;
        }
        parent.addView(v, new FrameLayout.LayoutParams(FrameLayout.LayoutParams.WRAP_CONTENT,
                FrameLayout.LayoutParams.WRAP_CONTENT));
        boolean firstOne = views.size() == 0;
        views.put(id, v);
        if (firstOne) {
            host.nativeViewsAppeared();
        }
        return "";
    }

    /** The view's events go to the interpreter's queue as "id 1F name 1F extra". */
    private void listen(final int id, View v, String name) {
        if (name.equals("click")) {
            v.setOnClickListener(new View.OnClickListener() {
                @Override public void onClick(View clicked) {
                    RexxHost.postNativeEvent(id + String.valueOf(FS) + "click" + FS);
                }
            });
        } else if (name.equals("change") && v instanceof CompoundButton) {
            ((CompoundButton) v).setOnCheckedChangeListener(new CompoundButton.OnCheckedChangeListener() {
                @Override public void onCheckedChanged(CompoundButton box, boolean checked) {
                    RexxHost.postNativeEvent(id + String.valueOf(FS) + "change" + FS + (checked ? "1" : "0"));
                }
            });
        } else if (name.equals("change") && v instanceof TextView) {
            ((TextView) v).addTextChangedListener(new TextWatcher() {
                @Override public void beforeTextChanged(CharSequence s, int start, int count, int after) { }
                @Override public void onTextChanged(CharSequence s, int start, int before, int count) { }
                @Override public void afterTextChanged(Editable s) {
                    RexxHost.postNativeEvent(id + String.valueOf(FS) + "change" + FS + s);
                }
            });
        } else {
            throw new IllegalArgumentException("view " + id + " has no event called " + name);
        }
    }

    private String deviceInfo() {
        DisplayMetrics metrics = activity.getResources().getDisplayMetrics();
        java.util.Locale locale = activity.getResources().getConfiguration().getLocales().get(0);
        StringBuilder info = new StringBuilder();
        info.append("sdk=").append(Build.VERSION.SDK_INT).append('\n');
        info.append("release=").append(Build.VERSION.RELEASE).append('\n');
        info.append("model=").append(Build.MODEL).append('\n');
        info.append("manufacturer=").append(Build.MANUFACTURER).append('\n');
        info.append("abi=").append(Build.SUPPORTED_ABIS.length > 0 ? Build.SUPPORTED_ABIS[0] : "").append('\n');
        info.append("locale=").append(locale.toLanguageTag()).append('\n');
        info.append("density=").append(metrics.density).append('\n');
        info.append("widthPx=").append(metrics.widthPixels).append('\n');
        info.append("heightPx=").append(metrics.heightPixels).append('\n');
        info.append("timezone=").append(java.util.TimeZone.getDefault().getID()).append('\n');
        info.append("filesDir=").append(activity.getFilesDir().getPath()).append('\n');
        info.append("cacheDir=").append(activity.getCacheDir().getPath());
        return info.toString();
    }
}
