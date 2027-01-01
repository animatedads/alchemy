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
import android.content.Intent;
import android.graphics.Color;
import android.graphics.Paint;
import android.graphics.Typeface;
import android.os.Build;
import android.text.Editable;
import android.text.TextWatcher;
import android.util.DisplayMetrics;
import android.util.SparseArray;
import android.util.TypedValue;
import android.app.AlertDialog;
import android.content.DialogInterface;
import android.graphics.BitmapFactory;
import android.text.InputType;
import android.view.Gravity;
import android.view.KeyEvent;
import android.view.MotionEvent;
import android.view.View;
import android.view.ViewGroup;
import android.view.inputmethod.InputMethodManager;
import android.widget.AdapterView;
import android.widget.ArrayAdapter;
import android.widget.Button;
import android.widget.ImageView;
import android.widget.ListView;
import android.widget.ProgressBar;
import android.widget.RadioButton;
import android.widget.ScrollView;
import android.widget.SeekBar;
import android.widget.Spinner;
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
        /** Android's file picker; the answer is the event "picked" of the root: token, then the copy's path or nothing. */
        void pickFile(String token, String mime);
        /** The program's own entries in the app's menu; none takes them away.  A choice is the root's event "menu". */
        void programMenu(String[] items);
        /** Another app's activity by an intent.  With a token the result is the root's event "activity":
         *  token, the result code, then lines: the data, each extra as key=value.  The answer: null, or why not. */
        String startIntent(String token, Intent intent);
        /** A program takes the intents that reach the app (the root's event "intent"), or no longer does. */
        void intentsWanted(boolean wanted);
        /** Android's question to the person.  The answer is the root's event "permission": token, then 1 or 0 for each (none: the question was not shown). */
        void askPermissions(String token, String[] names);
    }

    private static final char FS = '\u001f', RS = '\u001e', GS = '\u001d', BAD = '\u0001';
    private final Activity activity;
    private final DeviceAccess access;
    private final GameSounds sounds;
    private final CodeScanner scanner;
    // The views are made in a light theme on a light ground, as a dialog is.  In the app's
    // own dark theme their text was dim grey on dark (seen on the phone, 0.1-dev13).
    private final Context themed;
    private final FrameLayout root;
    private final Host host;
    private final SparseArray<View> views = new SparseArray<>();
    // a scroll view's children live in the frame inside it
    private final SparseArray<FrameLayout> insides = new SparseArray<>();
    // a list's or a combo's items
    private final SparseArray<ArrayAdapter<String>> adapters = new SparseArray<>();
    // a combo tells of a selection the program made itself; those are not events
    private final SparseArray<Integer> quiet = new SparseArray<>();
    // a table's columns and rows
    private final SparseArray<TableRows> tables = new SparseArray<>();

    /**
     * A list's or a combo's rows, with a text size a program may set (view.itemfont): in a
     * dialog laid out in dialog units the rows take the dialog's font and little padding,
     * on one line.  (With Android's own rows a tree in a narrow list broke each line in two.)
     */
    private final class SizedRows extends ArrayAdapter<String> {
        float sp;
        boolean fixed;
        android.graphics.drawable.Drawable[] faces;    // a picture for each row, or null
        String[] paints;           // each row's colours, or null

        SizedRows(Context context, int layout) {
            super(context, layout);
        }

        private View sized(View v, boolean tight) {
            if (sp > 0 && v instanceof TextView) {
                TextView t = (TextView) v;
                t.setTextSize(TypedValue.COMPLEX_UNIT_SP, sp);
                t.setTypeface(fixed ? Typeface.MONOSPACE : Typeface.DEFAULT);
                if (tight) {
                    int pad = (int) (sp * activity.getResources().getDisplayMetrics().scaledDensity * 0.45f);
                    t.setSingleLine(true);
                    t.setEllipsize(android.text.TextUtils.TruncateAt.END);
                    t.setMinHeight(0);
                    t.setMinimumHeight(0);
                    t.setPadding(pad, pad * 2 / 3, pad, pad * 2 / 3);
                }
            }
            return v;
        }

        @Override public View getView(int position, View old, ViewGroup parent) {
            View v = sized(super.getView(position, old, parent), true);
            if (faces != null && v instanceof TextView) {    // (rows are used again: no picture clears it)
                ((TextView) v).setCompoundDrawablesWithIntrinsicBounds(
                        position < faces.length ? faces[position] : null, null, null, null);
            }
            if (paints == null && old == null && parent instanceof ListView && v instanceof TextView) {
                ((TextView) v).setTextColor(0xFF202020);
                v.setBackground(rowBack());
            }
            if (paints != null && v instanceof TextView) {       // (used again: first as it is without them)
                boolean chosen = parent instanceof ListView && ((ListView) parent).isItemChecked(position);
                TextView t = (TextView) v;
                t.setTextColor(0xFF202020);
                t.setBackground(rowBack());
                if (!chosen) {
                    paint(t, paints, position, 0);
                }
            }
            return v;
        }

        @Override public View getDropDownView(int position, View old, ViewGroup parent) {
            return sized(super.getDropDownView(position, old, parent), false);
        }
    }

    /** A row of a list: the chosen one is light blue, as in a table (the theme's own can be as dark as the text). */
    private static android.graphics.drawable.Drawable rowBack() {
        android.graphics.drawable.StateListDrawable back = new android.graphics.drawable.StateListDrawable();
        back.addState(new int[] {android.R.attr.state_activated}, new android.graphics.drawable.ColorDrawable(0xFFBBDEFB));
        back.addState(new int[0], new android.graphics.drawable.ColorDrawable(0x00000000));
        return back;
    }

    /** A cell is given what "view.rowcolors" says of it. */
    private static void paint(TextView cell, String[] paints, int row, int column) {
        if (paints == null || row < 0 || row >= paints.length || paints[row].isEmpty()) {
            return;
        }
        for (String part : paints[row].split("\\|")) {
            String[] p = part.split(",", -1);
            if (p.length < 4 || !(p[0].equals("-1") || p[0].equals(String.valueOf(column)))) {
                continue;
            }
            if (!p[1].isEmpty()) {
                cell.setTextColor(Color.parseColor(p[1]));
            }
            if (!p[2].isEmpty()) {
                cell.setBackgroundColor(Color.parseColor(p[2]));
            }
            if (!p[3].isEmpty()) {
                cell.setTypeface(cell.getTypeface(), (p[3].contains("B") ? Typeface.BOLD : 0)
                        | (p[3].contains("I") ? Typeface.ITALIC : 0));
            }
        }
    }

    /** A table: a list whose rows are cells in columns; the first row shown is the titles. */
    private final class TableRows extends android.widget.BaseAdapter {
        String[] titles = new String[0];
        int[] widths = new int[0];
        final java.util.ArrayList<String[]> rows = new java.util.ArrayList<>();
        int selected = -1;
        float sp;
        boolean fixed;
        int headerId;              // the view's number, when its titles answer a touch (else 0)
        int offset;                // how far the columns are moved to the left, in pixels
        android.graphics.drawable.Drawable[] faces;    // a picture for each row, or null
        String[] paints;           // each row's colours, or null
        String[] checks;           // each row's check box: 1, 0 or nothing; null: none at all
        int checkId;               // the view's number, when its boxes answer a touch (else 0)
        int total() {
            int sum = 0;
            for (int w : widths) {
                sum += w;
            }
            return sum;
        }

        @Override public int getCount() { return rows.size() + 1; }
        @Override public Object getItem(int position) { return position == 0 ? titles : rows.get(position - 1); }
        @Override public long getItemId(int position) { return position; }
        @Override public boolean areAllItemsEnabled() { return false; }
        @Override public boolean isEnabled(int position) { return position > 0; }
        private boolean untitled() {
            for (String title : titles) {
                if (!title.isEmpty()) {
                    return false;
                }
            }
            return true;
        }
        /** Android's check box for a row, as high as its text; a touch on it is told, and does not choose the row. */
        private View box(final int row, final boolean on, TextView beside) {
            android.content.res.TypedArray a = themed.obtainStyledAttributes(new int[] {android.R.attr.listChoiceIndicatorMultiple});
            android.graphics.drawable.Drawable face = a.getDrawable(0);
            a.recycle();
            android.widget.ImageView box = new android.widget.ImageView(themed);
            box.setImageDrawable(face);
            box.setImageState(on ? new int[] {android.R.attr.state_enabled, android.R.attr.state_checked}
                    : new int[] {android.R.attr.state_enabled}, false);
            if (face != null) {
                face.jumpToCurrentState();
            }
            box.setScaleType(ImageView.ScaleType.FIT_CENTER);
            box.setMinimumWidth(Math.round(beside.getTextSize() * 2.4f));
            box.setContentDescription((on ? "checked: " : "not checked: ") + beside.getText());
            if (checkId != 0) {
                box.setOnClickListener(new View.OnClickListener() {
                    @Override public void onClick(View touched) {
                        RexxHost.postNativeEvent(checkId + String.valueOf(FS) + "check" + FS + row + " " + (on ? "0" : "1"));
                    }
                });
            }
            return box;
        }

        @Override public View getView(int position, View old, ViewGroup parent) {
            if (position == 0 && untitled()) {
                return new View(themed);         // no titles: the line has no height
            }
            android.widget.LinearLayout line = new android.widget.LinearLayout(themed);
            line.setOrientation(android.widget.LinearLayout.HORIZONTAL);
            String[] cells = position == 0 ? titles : rows.get(position - 1);
            int pad = (int) (6 * activity.getResources().getDisplayMetrics().density);
            if (sp > 0) {
                pad = (int) (sp * activity.getResources().getDisplayMetrics().scaledDensity * 0.35f);
            }
            for (int c = 0; c < widths.length; c++) {
                TextView cell = new TextView(themed);
                if (sp > 0) {
                    cell.setTextSize(TypedValue.COMPLEX_UNIT_SP, sp);
                    cell.setTextColor(0xFF202020);
                }
                cell.setText(c < cells.length ? cells[c] : "");
                cell.setSingleLine(true);
                cell.setEllipsize(android.text.TextUtils.TruncateAt.END);
                cell.setPadding(pad, pad, pad, pad);
                if (c == 0 && position > 0 && faces != null && position - 1 < faces.length) {
                    cell.setCompoundDrawablesWithIntrinsicBounds(faces[position - 1], null, null, null);
                    cell.setCompoundDrawablePadding(pad / 2);
                }
                if (position == 0 && headerId != 0) {
                    final String told = headerId + String.valueOf(FS) + "header" + FS + (c + 1);
                    cell.setOnClickListener(new View.OnClickListener() {
                        @Override public void onClick(View title) {
                            RexxHost.postNativeEvent(told);
                        }
                    });
                }
                if (position == 0) {
                    cell.setTypeface(Typeface.DEFAULT, Typeface.BOLD);
                } else if (fixed) {
                    cell.setTypeface(Typeface.MONOSPACE);
                }
                if (position > 0) {
                    paint(cell, position - 1 == selected ? null : paints, position - 1, c);
                }
                int wide = widths[c];
                if (c == 0 && position > 0 && checks != null && position - 1 < checks.length && !checks[position - 1].isEmpty()) {
                    View box = box(position, checks[position - 1].equals("1"), cell);
                    int room = Math.min(wide, box.getMinimumWidth());
                    line.addView(box, new android.widget.LinearLayout.LayoutParams(room,
                            android.widget.LinearLayout.LayoutParams.MATCH_PARENT));
                    wide -= room;
                    cell.setPadding(0, pad, pad, pad);
                }
                line.addView(cell, new android.widget.LinearLayout.LayoutParams(wide,
                        android.widget.LinearLayout.LayoutParams.WRAP_CONTENT));
            }
            line.scrollTo(offset, 0);
            line.setBackgroundColor(position == 0 ? 0xFFE0E0E0 : position - 1 == selected ? 0xFFBBDEFB : 0x00000000);
            return line;
        }
    }

    NativeViews(Activity activity, FrameLayout root, Host host) {
        this.activity = activity;
        this.access = new DeviceAccess(activity);
        this.sounds = new GameSounds(activity);
        scanner = new CodeScanner(activity, new CodeScanner.Answer() {
            @Override public void scanned(String token, String said) { RexxHost.postNativeEvent("0" + FS + "scanned" + FS + token + " " + said); }
        });
        this.themed = new android.view.ContextThemeWrapper(activity, android.R.style.Theme_DeviceDefault_Light);
        this.root = root;
        root.setBackgroundColor(0xFFFAFAFA);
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
        insides.clear();
        adapters.clear();
        quiet.clear();
        tables.clear();
        CanvasView.images.clear();
        sounds.end();
        scanner.end("");
        backWanted = false;
        keysWanted = false;
        host.intentsWanted(false);
        host.programMenu(new String[0]);
    }

    /** Main thread: the root has a new size (rotation, the keyboard): the program is told. */
    void rootResized(int width, int height) {
        RexxHost.postNativeEvent("0" + FS + "resize" + FS + width + " " + height);
    }

    int count() {
        return views.size();
    }

    private boolean backWanted;
    private boolean programText;     // the program is setting a text now (main thread)
    private boolean keysWanted;

    /** A hardware key, told to the root as "hwkey": code, then S C A.  It is not taken. */
    void keyPressed(KeyEvent e) {
        int code = e.getKeyCode();
        if (!keysWanted || views.size() == 0 || e.getAction() != KeyEvent.ACTION_DOWN
                || code == KeyEvent.KEYCODE_BACK) {
            return;
        }
        RexxHost.postNativeEvent("0" + FS + "hwkey" + FS + code + " " + (e.isShiftPressed() ? "S" : "")
                + (e.isCtrlPressed() ? "C" : "") + (e.isAltPressed() ? "A" : ""));
    }

    /** The Back key while the native views are shown: true if the program took it as an event. */
    boolean backPressed() {
        if (!backWanted || views.size() == 0) {
            return false;
        }
        RexxHost.postNativeEvent("0" + FS + "back" + FS);
        return true;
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

    /* what picture each view was given, for view.picturename */
    private final java.util.WeakHashMap<View, String> pictures = new java.util.WeakHashMap<>();

    /* one cell of a kept picture, the pixels of the colour mask ("r,g,b") made transparent;
       one pixel is one dp.  Null if the cell lies outside the picture. */
    private android.graphics.drawable.Drawable cell(android.graphics.Bitmap kept, int x, int y, int width,
            int height, String mask) {
        int w = Math.min(width, kept.getWidth() - x);
        int h = Math.min(height, kept.getHeight() - y);
        if (x < 0 || y < 0 || w < 1 || h < 1) {
            return null;
        }
        int[] pixels = new int[w * h];
        kept.getPixels(pixels, 0, w, x, y, w, h);
        if (!mask.isEmpty()) {
            String[] c = mask.split(",");
            int want = android.graphics.Color.rgb(Integer.parseInt(c[0]), Integer.parseInt(c[1]),
                    Integer.parseInt(c[2])) & 0xFFFFFF;
            for (int i = 0; i < pixels.length; i++) {
                if ((pixels[i] & 0xFFFFFF) == want) {
                    pixels[i] = 0;
                }
            }
        }
        android.graphics.Bitmap bitmap = android.graphics.Bitmap.createBitmap(pixels, w, h,
                android.graphics.Bitmap.Config.ARGB_8888);
        bitmap.setDensity(DisplayMetrics.DENSITY_MEDIUM);
        return new android.graphics.drawable.BitmapDrawable(activity.getResources(), bitmap);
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
            case "device.back":
                // "1": the Back key, while the native views are shown, is an event of the root
                // ("back") and does nothing else; "0": it is Android's again
                backWanted = field(f, 1).equals("1");
                return "";
            case "device.keys":
                keysWanted = field(f, 1).equals("1");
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
                // size, text[, "bold italic mono" each 1 or 0[, "dp": the size is in dp, not sp]]
                Paint paint = new Paint();
                paint.setTextSize(TypedValue.applyDimension(
                        field(f, 4).equals("dp") ? TypedValue.COMPLEX_UNIT_DIP : TypedValue.COMPLEX_UNIT_SP,
                        (float) Double.parseDouble(field(f, 1)), activity.getResources().getDisplayMetrics()));
                String[] face = field(f, 3).trim().split(" +");
                if (face.length == 3) {
                    paint.setTypeface(Typeface.create(face[2].equals("1") ? Typeface.MONOSPACE : Typeface.DEFAULT,
                            (face[0].equals("1") ? Typeface.BOLD : 0) | (face[1].equals("1") ? Typeface.ITALIC : 0)));
                }
                Paint.FontMetrics metrics = paint.getFontMetrics();
                return Math.round(paint.measureText(field(f, 2))) + " " + Math.round(metrics.descent - metrics.ascent);
            }
            case "root.clear":
                clear();
                return "";
            case "root.size": {
                // Before the Native tab has been shown it has no size of its own; it will
                // fill the frame it is in, so that frame's size is the answer.  (0.1-dev11
                // answered 0 0 here and a program laid itself out on nothing.)
                View sized = root;
                if ((root.getWidth() == 0 || root.getHeight() == 0) && root.getParent() instanceof View) {
                    sized = (View) root.getParent();
                }
                return sized.getWidth() + " " + sized.getHeight();
            }
            case "root.color":
                root.setBackgroundColor(Color.parseColor(field(f, 1)));
                return "";
            case "device.keyboard": {
                InputMethodManager keyboard = (InputMethodManager) activity.getSystemService(Context.INPUT_METHOD_SERVICE);
                if (field(f, 1).equals("show")) {
                    View target = number(f, 2) > 0 ? views.get(number(f, 2)) : null;
                    if (target == null) {
                        target = root;
                    }
                    target.requestFocus();
                    keyboard.showSoftInput(target, 0);
                } else {
                    keyboard.hideSoftInputFromWindow(root.getWindowToken(), 0);
                }
                return "";
            }
            case "device.menu": {
                String[] items = new String[Math.max(0, f.length - 1)];
                for (int i = 1; i < f.length; i++) {
                    items[i - 1] = field(f, i);
                }
                host.programMenu(items);
                return "";
            }
            case "view.popup":
                popup(number(f, 1), field(f, 2), f);
                return "";
            case "view.columns": {
                TableRows table = tables.get(number(f, 1));
                if (table == null) {
                    throw new IllegalArgumentException("view " + field(f, 1) + " is not a table");
                }
                int count = f.length - 2;
                table.titles = new String[count];
                table.widths = new int[count];
                for (int i = 0; i < count; i++) {
                    String[] parts = field(f, i + 2).split("\t", 2);
                    table.titles[i] = parts[0];
                    table.widths[i] = parts.length > 1 ? (int) Math.round(Double.parseDouble(parts[1].trim())) : 200;
                }
                table.notifyDataSetChanged();
                return "";
            }
            case "view.rows": {
                TableRows table = tables.get(number(f, 1));
                if (table == null) {
                    throw new IllegalArgumentException("view " + field(f, 1) + " is not a table");
                }
                table.rows.clear();
                for (int i = 2; i < f.length; i++) {
                    table.rows.add(field(f, i).split("\t", -1));
                }
                if (table.selected >= table.rows.size()) {
                    table.selected = -1;
                }
                table.notifyDataSetChanged();
                return "";
            }
            case "device.date": {
                // Android's date picker; the answer is the root's event "date": the token, then yyyy-mm-dd or nothing
                final String token = field(f, 1);
                String[] ymd = field(f, 2).split("-");
                java.util.Calendar now = java.util.Calendar.getInstance();
                int y = now.get(java.util.Calendar.YEAR), m = now.get(java.util.Calendar.MONTH), d = now.get(java.util.Calendar.DAY_OF_MONTH);
                if (ymd.length >= 3) {
                    y = number(ymd, 0); m = number(ymd, 1) - 1; d = Integer.parseInt(ymd[2].trim().substring(0, Math.min(2, ymd[2].trim().length())));
                }
                final boolean[] answered = {false};
                android.app.DatePickerDialog picker = new android.app.DatePickerDialog(themed,
                        new android.app.DatePickerDialog.OnDateSetListener() {
                            @Override public void onDateSet(android.widget.DatePicker view, int year, int month, int day) {
                                answered[0] = true;
                                RexxHost.postNativeEvent("0" + FS + "date" + FS + token + " "
                                        + String.format(java.util.Locale.ROOT, "%04d-%02d-%02d", year, month + 1, day));
                            }
                        }, y, m, d);
                long low = dayStart(field(f, 3)), high = dayStart(field(f, 4));
                if (low != Long.MIN_VALUE) {
                    picker.getDatePicker().setMinDate(low);
                }
                if (high != Long.MIN_VALUE && high >= low) {
                    picker.getDatePicker().setMaxDate(high);
                }
                picker.setOnDismissListener(new DialogInterface.OnDismissListener() {
                    @Override public void onDismiss(DialogInterface dismissed) {
                        if (!answered[0]) {
                            RexxHost.postNativeEvent("0" + FS + "date" + FS + token + " ");
                        }
                    }
                });
                picker.show();
                return "";
            }
            case "device.time": {
                // Android's time picker; the answer is the root's event "time": the token, then hh:mm or nothing
                final String token = field(f, 1);
                java.util.Calendar now = java.util.Calendar.getInstance();
                int hour = now.get(java.util.Calendar.HOUR_OF_DAY), minute = now.get(java.util.Calendar.MINUTE);
                if (field(f, 2).matches("\\d\\d:\\d\\d")) {
                    hour = Integer.parseInt(field(f, 2).substring(0, 2));
                    minute = Integer.parseInt(field(f, 2).substring(3));
                }
                final boolean[] answered = {false};
                android.app.TimePickerDialog picker = new android.app.TimePickerDialog(themed,
                        new android.app.TimePickerDialog.OnTimeSetListener() {
                            @Override public void onTimeSet(android.widget.TimePicker view, int h, int m) {
                                answered[0] = true;
                                RexxHost.postNativeEvent("0" + FS + "time" + FS + token + " "
                                        + String.format(java.util.Locale.ROOT, "%02d:%02d", h, m));
                            }
                        }, hour, minute, android.text.format.DateFormat.is24HourFormat(activity));
                picker.setOnDismissListener(new DialogInterface.OnDismissListener() {
                    @Override public void onDismiss(DialogInterface dismissed) {
                        if (!answered[0]) {
                            RexxHost.postNativeEvent("0" + FS + "time" + FS + token + " ");
                        }
                    }
                });
                picker.show();
                return "";
            }
            case "device.dialog":
                dialog(field(f, 1), field(f, 2), field(f, 3), f);
                return "";
            case "device.intent": {
                // token (empty: no result wanted), action, data, type, extras, chooser's title, package.
                // An extra is "kind key value", extras apart by FS-1 (0x1C); kinds: s text, i int, l long,
                // d double, b boolean (1 or 0), u a URI, a texts apart by tabs.
                Intent intent = new Intent(field(f, 2));
                String data = field(f, 3), type = field(f, 4);
                if (!data.isEmpty() && !type.isEmpty()) {
                    intent.setDataAndType(android.net.Uri.parse(data), type);
                } else if (!data.isEmpty()) {
                    intent.setData(android.net.Uri.parse(data));
                } else if (!type.isEmpty()) {
                    intent.setType(type);
                }
                for (String extra : field(f, 5).split("\u001c")) {
                    String[] p = extra.split(" ", 3);
                    if (p.length < 2 || p[1].isEmpty()) {
                        continue;
                    }
                    String value = p.length > 2 ? p[2] : "";
                    switch (p[0]) {
                        case "i": intent.putExtra(p[1], Integer.parseInt(value.trim())); break;
                        case "l": intent.putExtra(p[1], Long.parseLong(value.trim())); break;
                        case "d": intent.putExtra(p[1], Double.parseDouble(value.trim())); break;
                        case "b": intent.putExtra(p[1], value.trim().equals("1")); break;
                        case "u": intent.putExtra(p[1], android.net.Uri.parse(value)); break;
                        case "v": {
                            java.util.ArrayList<android.net.Uri> all = new java.util.ArrayList<>();
                            for (String one : value.split("\t")) { all.add(android.net.Uri.parse(one)); }
                            intent.putParcelableArrayListExtra(p[1], all);
                            break;
                        }
                        case "a": intent.putExtra(p[1], value.isEmpty() ? new String[0] : value.split("\t")); break;
                        default: intent.putExtra(p[1], value);
                    }
                }
                // files of this app in it: whoever is started may read those, and nothing else
                android.content.ClipData handed = null;
                for (String one : (data + " " + field(f, 5).replace('\t', ' ').replace('\u001c', ' ')).split(" ")) {
                    if (one.startsWith("content://" + HandedFiles.authority(activity) + "/")) {
                        android.content.ClipData.Item item = new android.content.ClipData.Item(android.net.Uri.parse(one));
                        if (handed == null) {
                            handed = new android.content.ClipData("", new String[] {type.isEmpty() ? "*/*" : type}, item);
                        } else {
                            handed.addItem(item);
                        }
                    }
                }
                if (handed != null) {
                    intent.setClipData(handed);
                    intent.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION);
                }
                if (!field(f, 7).isEmpty()) {
                    intent.setPackage(field(f, 7));
                }
                String why = host.startIntent(field(f, 1), field(f, 6).isEmpty() ? intent : Intent.createChooser(intent, field(f, 6)));
                if (why != null) {
                    throw new IllegalArgumentException(why);
                }
                return "";
            }
            case "file.hand":
                return HandedFiles.hand(activity, field(f, 1));
            case "device.intents":
                host.intentsWanted(field(f, 1).equals("1"));
                return "";
            // what access.cls asks (DeviceAccess)
            case "scan.open":                    // token, kinds, the hint, the words for light and close: the root's event "scanned"
                scanner.open(field(f, 1), field(f, 2), field(f, 3), field(f, 4), field(f, 5));
                return "";
            case "scan.file":
                return CodeScanner.file(field(f, 1), field(f, 2));
            case "app.name":
                return String.valueOf(activity.getApplicationInfo().loadLabel(activity.getPackageManager()));
            case "app.package":
                return activity.getPackageName();
            case "permission.check":
                return access.check(field(f, 1));
            case "permission.ask":               // token, the permissions: the root's event "permission"
                host.askPermissions(field(f, 1), java.util.Arrays.copyOfRange(f, 2, f.length));
                return "";
            case "permission.allfiles":
                return DeviceAccess.allFiles();
            case "location.on":
                return access.locationOn();
            case "location.get":                 // token, milliseconds to wait
                access.location(field(f, 1), number(f, 2));
                return "";
            case "contacts.read":                // token, words of the name or "", the most wanted
                access.contacts(field(f, 1), field(f, 2), number(f, 3));
                return "";
            case "storage.folders":
                return access.folders();
            case "device.pick":
                host.pickFile(field(f, 1), field(f, 2).isEmpty() ? "*/*" : field(f, 2));
                return "";
            case "sound.start": sounds.start(); return "";
            case "sound.end": sounds.end(); return "";
            case "sound.load": sounds.load(field(f, 1), field(f, 2)); return "";
            case "sound.play": sounds.play(field(f, 1), Float.parseFloat(field(f, 2)), Float.parseFloat(field(f, 3)), false); return "";
            case "sound.loop": sounds.play(field(f, 1), Float.parseFloat(field(f, 2)), field(f, 3).isEmpty() ? 0 : Float.parseFloat(field(f, 3)), true); return "";
            case "sound.stop": sounds.stop(field(f, 1)); return "";
            case "sound.unload": sounds.unload(field(f, 1)); return "";
            case "sound.music": sounds.music(field(f, 1), field(f, 2).equals("1")); return "";
            case "device.vibrate": sounds.vibrate(number(f, 1)); return "";
            case "surface.frame": {        // a game's tick: what changed (GameScene.java has the commands)
                View v = view(f);
                if (!(v instanceof GameSurfaceView)) {
                    throw new IllegalArgumentException("view " + field(f, 1) + " is not a surface");
                }
                for (int i = 3; i < f.length; i++) {
                    f[i] = f[i].replace(GS, FS);
                }
                ((GameSurfaceView) v).frame(number(f, 2), f, 3);
                return "";
            }
            case "surface.stats": {
                View v = view(f);
                return v instanceof GameSurfaceView ? ((GameSurfaceView) v).stats() : "0 0 0";
            }
            case "canvas.draw": {
                View v = view(f);
                if (!(v instanceof CanvasView)) {
                    throw new IllegalArgumentException("view " + field(f, 1) + " is not a canvas");
                }
                for (int i = 2; i < f.length; i++) {
                    f[i] = f[i].replace(GS, FS);
                }
                ((CanvasView) v).draw(f, 2);
                return "";
            }
            case "image.put": {
                // name, then a file's path or "base64:" and the bytes of a PNG, JPEG, GIF, BMP or WebP
                String from = field(f, 2);
                android.graphics.Bitmap bitmap;
                if (from.startsWith("base64:")) {
                    byte[] bytes = android.util.Base64.decode(from.substring(7), android.util.Base64.DEFAULT);
                    bitmap = BitmapFactory.decodeByteArray(bytes, 0, bytes.length);
                } else {
                    bitmap = BitmapFactory.decodeFile(from);
                }
                if (bitmap == null) {
                    return "0";
                }
                CanvasView.images.put(field(f, 1), bitmap);
                return "1 " + bitmap.getWidth() + " " + bitmap.getHeight();
            }
            case "image.has":
                return CanvasView.images.containsKey(field(f, 1)) ? "1" : "0";
            case "view.order": {
                // "back": behind its parent's other views; "front": before them
                View v = view(f);
                if (v.getParent() instanceof ViewGroup) {
                    ViewGroup parent = (ViewGroup) v.getParent();
                    // A button has a height of its own above the screen (Material's elevation) and is
                    // drawn, and touched, before any view of none, whatever their order: "front"
                    // lifts the view above that; it casts no shadow, having no background.
                    if (field(f, 2).equals("back")) {
                        v.setTranslationZ(0);
                        parent.removeView(v);
                        parent.addView(v, 0);
                    } else {
                        v.setTranslationZ(16 * activity.getResources().getDisplayMetrics().density);
                        v.bringToFront();
                    }
                }
                return "";
            }
            case "canvas.save": {
                View v = view(f);
                if (!(v instanceof CanvasView)) {
                    throw new IllegalArgumentException("view " + field(f, 1) + " is not a canvas");
                }
                try {
                    ((CanvasView) v).save(field(f, 2));
                } catch (java.io.IOException e) {
                    throw new IllegalStateException(e.getMessage());
                }
                return "";
            }
            case "view.items": {
                View v = view(f);
                ArrayAdapter<String> adapter = adapters.get(number(f, 1));
                if (adapter == null) {
                    throw new IllegalArgumentException("view " + field(f, 1) + " has no items");
                }
                adapter.setNotifyOnChange(false);
                adapter.clear();
                for (int i = 2; i < f.length; i++) {
                    adapter.add(field(f, i));
                }
                adapter.notifyDataSetChanged();
                if (v instanceof Spinner) {
                    quiet.put(number(f, 1), ((Spinner) v).getSelectedItemPosition());
                }
                return "";
            }
            case "view.select": {
                View v = view(f);
                int index = number(f, 2) - 1;
                if (tables.get(number(f, 1)) != null) {
                    TableRows table = tables.get(number(f, 1));
                    table.selected = index < table.rows.size() ? index : -1;
                    table.notifyDataSetChanged();
                    if (table.selected >= 0 && !field(f, 3).equals("keep")) {
                        reveal((ListView) v, table.selected + 1, false);
                    }
                } else if (v instanceof Spinner) {
                    quiet.put(number(f, 1), index);
                    ((Spinner) v).setSelection(Math.max(index, 0));
                } else if (v instanceof ListView) {
                    ListView list = (ListView) v;
                    if (index < 0) {
                        list.clearChoices();
                        list.requestLayout();
                    } else {
                        list.setItemChecked(index, true);
                        if (!field(f, 3).equals("keep")) {
                            reveal(list, index, false);
                        }
                    }
                } else {
                    throw new IllegalArgumentException("view " + field(f, 1) + " has nothing to select");
                }
                return "";
            }
            case "view.reveal": {
                View v = view(f);
                if (v instanceof ListView) {      // (a table's titles are its line 0)
                    int line = tables.get(number(f, 1)) != null ? number(f, 2) : number(f, 2) - 1;
                    reveal((ListView) v, line, field(f, 3).equals("top"));
                }
                return "";
            }
            case "view.value": {
                View v = view(f);
                if (!(v instanceof ProgressBar)) {
                    throw new IllegalArgumentException("view " + field(f, 1) + " has no value");
                }
                ProgressBar bar = (ProgressBar) v;
                if (!field(f, 3).isEmpty()) {
                    bar.setMax(number(f, 3));
                }
                bar.setProgress(number(f, 2));
                return "";
            }
            case "view.check": {
                View v = view(f);
                if (!(v instanceof CompoundButton)) {
                    throw new IllegalArgumentException("view " + field(f, 1) + " cannot be checked");
                }
                // "2": neither on nor off, a grey tick (a box of three states)
                boolean neither = field(f, 2).equals("2");
                CompoundButton box = (CompoundButton) v;
                if (neither && !tints.containsKey(v)) {
                    tints.put(v, box.getButtonTintList());
                    box.setButtonTintList(android.content.res.ColorStateList.valueOf(0xFFBDBDBD));
                } else if (!neither && tints.containsKey(v)) {
                    box.setButtonTintList(tints.remove(v));
                }
                quiet.put(number(f, 1), neither || truth(field(f, 2)) ? 1 : 0);
                box.setChecked(neither || truth(field(f, 2)));
                quiet.remove(number(f, 1));
                return "";
            }
            case "view.hint": {
                View v = view(f);
                if (v instanceof TextView) {
                    ((TextView) v).setHint(field(f, 2));
                }
                return "";
            }
            case "view.image": {
                View v = view(f);
                if (!(v instanceof ImageView)) {
                    throw new IllegalArgumentException("view " + field(f, 1) + " is not an image");
                }
                android.graphics.Bitmap bitmap = BitmapFactory.decodeFile(field(f, 2));
                if (bitmap == null) {
                    throw new IllegalArgumentException("not a picture that can be read: " + field(f, 2));
                }
                ((ImageView) v).setImageBitmap(bitmap);
                return "";
            }
            case "view.picture": {
                View v = view(f);
                String name = field(f, 2);
                pictures.put(v, name.isEmpty() ? "" : name + " " + field(f, 3) + " " + field(f, 4) + " " + field(f, 5));
                android.graphics.Bitmap kept = name.isEmpty() ? null : CanvasView.images.get(name);
                boolean behind = field(f, 3).startsWith("behind");       // under what the view holds, not over it
                if (kept == null) {
                    if (behind) {
                        v.setBackground(null);
                    } else {
                        v.setForeground(null);
                    }
                    return "";
                }
                // a copy at 160 dpi: one pixel of the program's picture is one dp
                android.graphics.Bitmap bitmap = kept.copy(android.graphics.Bitmap.Config.ARGB_8888, false);
                bitmap.setDensity(DisplayMetrics.DENSITY_MEDIUM);
                android.graphics.drawable.Drawable face =
                        new android.graphics.drawable.BitmapDrawable(activity.getResources(), bitmap);
                String mode = field(f, 3);
                if (behind) {
                    android.graphics.drawable.BitmapDrawable back = (android.graphics.drawable.BitmapDrawable) face;
                    if (mode.equals("behindtile")) {
                        back.setTileModeXY(android.graphics.Shader.TileMode.REPEAT, android.graphics.Shader.TileMode.REPEAT);
                    } else {
                        back.setGravity(mode.equals("behindfit") ? android.view.Gravity.FILL
                                : android.view.Gravity.LEFT | android.view.Gravity.TOP);
                    }
                    v.setBackground(back);
                    return "";
                }
                if (mode.equals("fit")) {
                    v.setForegroundGravity(android.view.Gravity.FILL);
                } else if (mode.equals("at")) {
                    float d = activity.getResources().getDisplayMetrics().density;
                    int x = Math.round(Float.parseFloat(field(f, 4)) * d);
                    int y = Math.round(Float.parseFloat(field(f, 5)) * d);
                    face = new android.graphics.drawable.InsetDrawable(face, x, y, 0, 0);
                    v.setForegroundGravity(android.view.Gravity.LEFT | android.view.Gravity.TOP);
                } else {
                    v.setForegroundGravity(android.view.Gravity.CENTER);
                }
                v.setForeground(face);
                return "";
            }
            case "view.icon": {
                View v = view(f);
                String name = field(f, 2);
                android.graphics.Bitmap kept = CanvasView.images.get(name);
                if (kept == null) {
                    return "";
                }
                int x = Math.max(0, number(f, 3)), y = Math.max(0, number(f, 4));
                android.graphics.drawable.Drawable face =
                        cell(kept, x, y, number(f, 5), number(f, 6), field(f, 7));
                if (face == null) {
                    return "";
                }
                pictures.put(v, name + " " + x + " " + y + " " + field(f, 8));
                String side = field(f, 8);
                if (v instanceof TextView && !side.equals("center")) {
                    v.setForeground(null);
                    ((TextView) v).setCompoundDrawablesWithIntrinsicBounds(side.equals("left") ? face : null,
                            side.equals("top") ? face : null, side.equals("right") ? face : null,
                            side.equals("bottom") ? face : null);
                } else {
                    if (v instanceof TextView) {
                        ((TextView) v).setCompoundDrawablesWithIntrinsicBounds(null, null, null, null);
                    }
                    v.setForegroundGravity(android.view.Gravity.CENTER);
                    v.setForeground(face);
                }
                return "";
            }
            case "view.rowpictures": {
                View v = view(f);
                android.graphics.drawable.Drawable[] faces = new android.graphics.drawable.Drawable[f.length - 2];
                StringBuilder names = new StringBuilder();
                for (int i = 2; i < f.length; i++) {
                    String[] p = f[i].split("\t", -1);
                    if (p.length >= 5 && CanvasView.images.containsKey(p[0])) {
                        faces[i - 2] = cell(CanvasView.images.get(p[0]), Integer.parseInt(p[1]), Integer.parseInt(p[2]),
                                Integer.parseInt(p[3]), Integer.parseInt(p[4]), p.length > 5 ? p[5] : "");
                    }
                    names.append(i > 2 ? "|" : "").append(p[0]);
                }
                pictures.put(v, names.toString());
                TableRows table = tables.get(number(f, 1));
                ArrayAdapter<String> list = adapters.get(number(f, 1));
                if (table != null) {
                    table.faces = faces;
                    table.notifyDataSetChanged();
                } else if (list instanceof SizedRows) {
                    ((SizedRows) list).faces = faces;
                    list.notifyDataSetChanged();
                }
                return "";
            }
            case "view.rowchecks": {
                TableRows table = tables.get(number(f, 1));
                if (table == null) {
                    throw new IllegalArgumentException("view " + field(f, 1) + " is not a table");
                }
                table.checks = f.length > 2 ? java.util.Arrays.copyOfRange(f, 2, f.length) : null;
                table.notifyDataSetChanged();
                return "";
            }
            case "view.rowcolors": {
                // one field for each row: its parts apart by "|", each "column,text,back,style" (column -1: the
                // whole row; a colour or style may be empty; style of B and I); "" for a row as it is
                int id = number(f, 1);
                String[] paints = java.util.Arrays.copyOfRange(f, 2, f.length);
                if (tables.get(id) != null) {
                    tables.get(id).paints = paints;
                    tables.get(id).notifyDataSetChanged();
                } else if (adapters.get(id) instanceof SizedRows) {
                    ((SizedRows) adapters.get(id)).paints = paints;
                    adapters.get(id).notifyDataSetChanged();
                }
                return "";
            }
            case "view.picturename": {
                String shown = pictures.get(view(f));
                return shown == null ? "" : shown;
            }
            case "view.focus":
                view(f).requestFocus();
                return "";
            case "view.itemfont": {
                // the text size of a list's, a combo's or a table's rows, in sp
                float sp = (float) Double.parseDouble(field(f, 2));
                ArrayAdapter<String> rows = adapters.get(number(f, 1));
                if (rows instanceof SizedRows) {
                    ((SizedRows) rows).sp = sp;
                    ((SizedRows) rows).fixed = truth(field(f, 3));
                    rows.notifyDataSetChanged();
                }
                TableRows table = tables.get(number(f, 1));
                if (table != null) {
                    table.sp = sp;
                    table.fixed = truth(field(f, 3));
                    table.notifyDataSetChanged();
                }
                return "";
            }
            case "view.intoview": {
                final View v = view(f);
                v.post(new Runnable() {             // (once after the new places are asked for, and once after they are taken)
                    @Override public void run() {
                        v.post(new Runnable() {
                            @Override public void run() {
                                if (v instanceof EditText && v.isFocused()) {
                                    ((EditText) v).bringPointIntoView(Math.max(0, ((EditText) v).getSelectionEnd()));
                                }
                                if (!(v instanceof EditText) || v.getHeight() < 200) {
                                    v.requestRectangleOnScreen(new android.graphics.Rect(0, 0, v.getWidth(), v.getHeight()), false);
                                }
                            }
                        });
                    }
                });
                return "";
            }
            case "view.scale": {
                View v = view(f);
                float factor = (float) Double.parseDouble(field(f, 2));
                v.setPivotX(0);
                v.setPivotY(0);
                v.setScaleX(factor);
                v.setScaleY(factor);
                return "";
            }
            case "view.outline": {
                // a thin line round a view, over its background and under its text; no colour: none
                if (field(f, 2).isEmpty()) {
                    view(f).setForeground(null);
                } else {
                    android.graphics.drawable.GradientDrawable line = new android.graphics.drawable.GradientDrawable();
                    line.setColor(0x00000000);
                    line.setStroke(Math.max(1, Math.round(activity.getResources().getDisplayMetrics().density)),
                            Color.parseColor(field(f, 2)));
                    view(f).setForeground(line);
                }
                return "";
            }
            case "view.side": {
                // the side of its text a check box or radio button has its mark on: left or right
                View v = view(f);
                boolean right = field(f, 2).equals("right");
                v.setLayoutDirection(right ? View.LAYOUT_DIRECTION_RTL : View.LAYOUT_DIRECTION_LTR);
                v.setTextDirection(View.TEXT_DIRECTION_LTR);
                if (v instanceof TextView) {
                    ((TextView) v).setGravity(Gravity.LEFT | Gravity.CENTER_VERTICAL);
                }
                return "";
            }
            case "view.keys":             // 0: a real keyboard's keys do nothing in this view of themselves
                view(f).setFocusable(truth(field(f, 2)));
                return "";
            case "view.turn":
                view(f).setRotation(number(f, 2));
                return "";
            case "view.gravity": {
                // where a view's text sits: left, center or right; top, middle or bottom
                View v = view(f);
                if (v instanceof TextView) {
                    String h = field(f, 2), w = field(f, 3);
                    int g = h.equals("center") ? Gravity.CENTER_HORIZONTAL : h.equals("right") ? Gravity.END : Gravity.START;
                    g |= w.equals("top") ? Gravity.TOP : w.equals("bottom") ? Gravity.BOTTOM : Gravity.CENTER_VERTICAL;
                    ((TextView) v).setGravity(g);
                }
                return "";
            }
            case "view.lines": {
                // the most lines a text is shown in; what does not fit ends in an ellipsis, or is cut off ("clip")
                View v = view(f);
                if (v instanceof TextView) {
                    int lines = Math.max(1, number(f, 2));
                    ((TextView) v).setMaxLines(lines);
                    // "clip": what does not fit is cut off as it is (a narrow button shows more of its word so)
                    ((TextView) v).setEllipsize(field(f, 3).equals("clip") ? null : android.text.TextUtils.TruncateAt.END);
                }
                return "";
            }
            case "view.compact": {
                // A view placed in a small rectangle (a dialog laid out in dialog units): no
                // least size of its own, and the padding given, in pixels.
                View v = view(f);
                int pad = number(f, 2);
                v.setMinimumHeight(0);
                v.setMinimumWidth(0);
                if (v instanceof TextView) {
                    TextView t = (TextView) v;
                    t.setMinHeight(0);
                    t.setMinWidth(0);
                    t.setMinimumHeight(0);
                    t.setMinimumWidth(0);
                    t.setIncludeFontPadding(false);
                }
                v.setPadding(pad, v instanceof EditText ? 0 : pad / 2, pad, v instanceof EditText ? 0 : pad / 2);
                return "";
            }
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
                TextView shown = (TextView) v;
                // For a box that asked for it ("quiet") the program's own text is not an event:
                // told back late, an older one looked like typing and took the place of a newer
                // in ooDialog's native renderer (0.1-dev45).  And the limits are
                // for what is typed, not for the program's own text.
                android.text.InputFilter[] kept = shown.getFilters();
                EditRules asked = editing.get(v);
                programText = asked != null && asked.quiet;
                try {
                    if (asked != null) {
                        shown.setFilters(new android.text.InputFilter[0]);
                    }
                    shown.setText(field(f, 2));
                    shown.setFilters(kept);
                } finally {
                    programText = false;
                }
                return "";
            }
            case "view.edit":
                editSetting(view(f), field(f, 2), field(f, 3));
                return "";
            case "view.get": {
                View v = view(f);
                String what = field(f, 2);
                if (what.equals("text")) {
                    return v instanceof TextView ? ((TextView) v).getText().toString() : "";
                }
                if (what.equals("checked")) {
                    return v instanceof CompoundButton && ((CompoundButton) v).isChecked() ? "1" : "0";
                }
                if (what.equals("selection")) {        // in bytes, as a Rexx string counts
                    if (!(v instanceof TextView)) {
                        return "0 0";
                    }
                    String all = ((TextView) v).getText().toString();
                    return bytesBefore(all, ((TextView) v).getSelectionStart()) + " "
                            + bytesBefore(all, ((TextView) v).getSelectionEnd());
                }
                if (what.equals("firstline")) {
                    android.text.Layout lines = v instanceof TextView ? ((TextView) v).getLayout() : null;
                    return lines == null ? "0" : String.valueOf(lines.getLineForVertical(v.getScrollY()));
                }
                if (what.equals("toprow")) {
                    if (!(v instanceof ListView)) {
                        return "0";
                    }
                    int first = ((ListView) v).getFirstVisiblePosition();
                    return String.valueOf(tables.get(number(f, 1)) != null ? Math.max(1, first) : first + 1);
                }
                if (what.equals("rowat")) {            // the row (from 1, 0 none) and column (from 0) at a point, in dp
                    if (!(v instanceof ListView)) {
                        return "0 0";
                    }
                    float density = activity.getResources().getDisplayMetrics().density;
                    int px = Math.round(Float.parseFloat(field(f, 3)) * density);
                    int at = ((ListView) v).pointToPosition(px, Math.round(Float.parseFloat(field(f, 4)) * density));
                    TableRows table = tables.get(number(f, 1));
                    if (table == null) {
                        return (at + 1) + " 0";
                    }
                    int column = 0;
                    for (int c = 0, edge = -table.offset; c < table.widths.length; c++) {
                        edge += table.widths[c];
                        if (px < edge) {
                            column = c;
                            break;
                        }
                    }
                    return Math.max(0, at) + " " + column;
                }
                if (what.equals("rowplace")) {         // a row on the screen (from 1): top and height in dp; "" when out of sight
                    if (!(v instanceof ListView)) {
                        return "";
                    }
                    int at = number(f, 3) - (tables.get(number(f, 1)) != null ? 0 : 1);
                    View row = ((ListView) v).getChildAt(at - ((ListView) v).getFirstVisiblePosition());
                    float density = activity.getResources().getDisplayMetrics().density;
                    return row == null ? "" : Math.round(row.getTop() / density) + " " + Math.round(row.getHeight() / density);
                }
                if (what.equals("size")) {
                    return v.getWidth() + " " + v.getHeight();
                }
                if (what.equals("selected")) {
                    if (tables.get(number(f, 1)) != null) {
                        return String.valueOf(tables.get(number(f, 1)).selected + 1);
                    }
                    if (v instanceof Spinner) {
                        return String.valueOf(((Spinner) v).getSelectedItemPosition() + 1);
                    }
                    if (v instanceof ListView) {
                        return String.valueOf(((ListView) v).getCheckedItemPosition() + 1);
                    }
                    return "0";
                }
                if (what.equals("value")) {
                    return v instanceof ProgressBar ? String.valueOf(((ProgressBar) v).getProgress()) : "0";
                }
                if (what.equals("pixel")) {
                    return v instanceof CanvasView ? ((CanvasView) v).pixel(number(f, 3), number(f, 4)) : "";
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
                if (view(f) instanceof GameSurfaceView) {
                    if (!field(f, 2).equals("touch") && !field(f, 2).equals("pause") && !field(f, 2).equals("resume")) {
                        throw new IllegalArgumentException("view " + field(f, 1) + " has no event called " + field(f, 2));
                    }
                    return "";                 // (it tells these three itself)
                }
                listen(number(f, 1), view(f), field(f, 2));
                return "";
            case "view.click":
                view(f).performClick();
                return "";
            case "view.remove": {
                View v = views.get(number(f, 1));
                if (v == null) {
                    return "";                // (it is gone already, with its window: 0.1-dev66)
                }
                if (v.getParent() instanceof ViewGroup) {
                    ((ViewGroup) v.getParent()).removeView(v);
                }
                dragWanted.remove(Integer.valueOf(number(f, 1)));
                views.remove(number(f, 1));
                insides.remove(number(f, 1));
                adapters.remove(number(f, 1));
                tables.remove(number(f, 1));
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
                v = new TextView(themed);
                ((TextView) v).setTextColor(0xFF202020);      // (the theme's own is a pale grey, as of something disabled)
                break;
            case "button":
                Button button = new Button(themed);
                button.setAllCaps(false);
                v = button;
                break;
            case "edit":
                EditText edit = new EditText(themed);
                edit.setSingleLine(true);
                v = edit;
                break;
            case "check":
                v = new CheckBox(themed);
                break;
            case "panel":
                v = new FrameLayout(themed);
                break;
            case "radio":
                v = new RadioButton(themed);
                break;
            case "memo": {
                EditText memo = new EditText(themed);
                memo.setInputType(InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_FLAG_MULTI_LINE
                        | InputType.TYPE_TEXT_FLAG_NO_SUGGESTIONS);
                memo.setGravity(Gravity.TOP | Gravity.START);
                memo.setHorizontallyScrolling(false);
                v = memo;
                break;
            }
            case "list": {
                ListView list = new ListView(themed);
                list.setChoiceMode(ListView.CHOICE_MODE_SINGLE);
                ArrayAdapter<String> adapter = new SizedRows(themed, android.R.layout.simple_list_item_activated_1);
                list.setAdapter(adapter);
                adapters.put(id, adapter);
                v = list;
                break;
            }
            case "combo": {
                Spinner spinner = new Spinner(themed);
                ArrayAdapter<String> adapter = new SizedRows(themed, android.R.layout.simple_spinner_item);
                adapter.setDropDownViewResource(android.R.layout.simple_spinner_dropdown_item);
                spinner.setAdapter(adapter);
                adapters.put(id, adapter);
                v = spinner;
                break;
            }
            case "table": {
                ListView list = new ListView(themed);
                TableRows rows = new TableRows();
                list.setAdapter(rows);
                tables.put(id, rows);
                v = list;
                break;
            }
            case "progress":
                v = new ProgressBar(themed, null, android.R.attr.progressBarStyleHorizontal);
                break;
            case "slider":
                v = new SeekBar(themed);
                break;
            case "image": {
                ImageView image = new ImageView(themed);
                image.setScaleType(ImageView.ScaleType.FIT_CENTER);
                v = image;
                break;
            }
            case "scroll": {
                ScrollView scroll = new ScrollView(themed);
                FrameLayout inside = new FrameLayout(themed);
                scroll.addView(inside, new FrameLayout.LayoutParams(FrameLayout.LayoutParams.MATCH_PARENT,
                        FrameLayout.LayoutParams.WRAP_CONTENT));
                insides.put(id, inside);
                v = scroll;
                break;
            }
            case "canvas":
                v = new CanvasView(themed);
                break;
            case "surface":                // a game's screen: it tells its touch, pause and resume itself
                v = new GameSurfaceView(themed, id);
                break;
            default:
                throw new IllegalArgumentException("there is no kind of view called " + kind);
        }
        if (kind.equals("table")) {
            // A table wider than its view moves sideways under a level drag (a list-view's
            // columns past the right edge could not be reached before 0.1-dev22).
            final TableRows rows = tables.get(id);
            final ListView list = (ListView) v;
            final int slop = android.view.ViewConfiguration.get(activity).getScaledTouchSlop();
            v.setOnTouchListener(new View.OnTouchListener() {
                private float downX, downY;
                private int startOffset;
                private boolean sideways;
                private float rawDownY;
                @Override public boolean onTouch(View touched, MotionEvent e) {
                    if (rowDrag(id, (ListView) touched, e)) {
                        return true;
                    }
                    int action = e.getActionMasked();
                    if (action == MotionEvent.ACTION_DOWN) {
                        rawDownY = e.getRawY();
                    }
                    if (touched.getParent() != null) {       // (at its end an upright drag is the outer view's)
                        boolean own = action != MotionEvent.ACTION_UP && action != MotionEvent.ACTION_CANCEL;
                        float moved = e.getRawY() - rawDownY;
                        if (action == MotionEvent.ACTION_MOVE && !sideways && Math.abs(moved) > slop) {
                            own = touched.canScrollVertically(moved < 0 ? 1 : -1);
                        }
                        touched.getParent().requestDisallowInterceptTouchEvent(own);
                    }
                    if (action == MotionEvent.ACTION_DOWN) {
                        downX = e.getX(); downY = e.getY(); startOffset = rows.offset; sideways = false;
                        return false;
                    }
                    int most = Math.max(0, rows.total() - list.getWidth());
                    if (action == MotionEvent.ACTION_MOVE && !sideways && most > 0
                            && Math.abs(e.getX() - downX) > slop && Math.abs(e.getX() - downX) > 2 * Math.abs(e.getY() - downY)) {
                        sideways = true;
                        MotionEvent cancel = MotionEvent.obtain(e);
                        cancel.setAction(MotionEvent.ACTION_CANCEL);
                        list.onTouchEvent(cancel);
                        cancel.recycle();
                    }
                    if (!sideways) {
                        return false;
                    }
                    rows.offset = Math.max(0, Math.min(most, startOffset - Math.round(e.getX() - downX)));
                    for (int i = 0; i < list.getChildCount(); i++) {
                        list.getChildAt(i).scrollTo(rows.offset, 0);
                    }
                    return true;
                }
            });
        } else if (v instanceof ListView || kind.equals("memo")) {
            // A list, a table or a memo scrolls its own content.  Inside a scroll view that
            // itself has something to scroll, the outer one took every drag and the list
            // could not be moved (seen on the phone, 0.1-dev15: with the keyboard up the
            // last row of nativekit's list could not be reached).  A drag that starts on
            // such a view is its own, until it is at its end: then the outer one goes on
            // (0.1-dev51: a list whose lower part the keyboard covers).
            v.setOnTouchListener(new View.OnTouchListener() {
                private float downY;
                @Override public boolean onTouch(View touched, MotionEvent e) {
                    if (touched instanceof ListView && rowDrag(id, (ListView) touched, e)) {
                        return true;
                    }
                    int action = e.getActionMasked();
                    if (action == MotionEvent.ACTION_DOWN) {
                        downY = e.getRawY();
                    }
                    boolean own = action != MotionEvent.ACTION_UP && action != MotionEvent.ACTION_CANCEL;
                    float moved = e.getRawY() - downY;
                    if (action == MotionEvent.ACTION_MOVE && Math.abs(moved) > slopOf(touched)) {
                        own = touched.canScrollVertically(moved < 0 ? 1 : -1);
                    }
                    if (touched.getParent() != null) {
                        touched.getParent().requestDisallowInterceptTouchEvent(own);
                    }
                    return false;
                }
            });
        }
        ViewGroup parent = root;
        if (parentId != 0) {
            View p = views.get(parentId);
            if (insides.get(parentId) != null) {
                p = insides.get(parentId);
            }
            if (!(p instanceof FrameLayout) || p instanceof ScrollView) {
                throw new IllegalArgumentException("view " + parentId + " is not a panel or a scroll");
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
        } else if (name.equals("repeat")) {
            // held down it is pressed again and again: after half a second, ten times a second
            v.setOnTouchListener(new View.OnTouchListener() {
                private int times;
                private final Runnable again = new Runnable() {
                    @Override public void run() {
                        if (held == null || !held.isAttachedToWindow() || !held.isEnabled()) {
                            return;
                        }
                        times++;
                        RexxHost.postNativeEvent(id + String.valueOf(FS) + "click" + FS);
                        held.postDelayed(this, 100);
                    }
                };
                private View held;
                @Override public boolean onTouch(View touched, MotionEvent e) {
                    int action = e.getActionMasked();
                    if (action == MotionEvent.ACTION_DOWN) {
                        times = 0;
                        held = touched;
                        touched.removeCallbacks(again);
                        touched.postDelayed(again, 500);
                    } else if (action == MotionEvent.ACTION_UP || action == MotionEvent.ACTION_CANCEL) {
                        touched.removeCallbacks(again);
                        held = null;
                        if (times > 0) {             // (letting go is not one press more)
                            touched.setPressed(false);
                            touched.cancelLongPress();
                            return true;
                        }
                    }
                    return false;
                }
            });
        } else if (name.equals("header") && tables.get(id) != null) {
            tables.get(id).headerId = id;
            tables.get(id).notifyDataSetChanged();
        } else if (name.equals("check") && tables.get(id) != null) {
            tables.get(id).checkId = id;
            tables.get(id).notifyDataSetChanged();
        } else if (name.equals("drag") && v instanceof ListView) {
            dragWanted.add(id);            // (told by the list's own touch listener: rowDrag)
        } else if (name.equals("release") && v instanceof SeekBar) {
            // told by the "change" listener's onStopTrackingTouch
        } else if (name.equals("enter") && v instanceof TextView) {
            // told by the listener that "view.edit ... enter 1" sets
        } else if (name.equals("focus")) {
            v.setOnFocusChangeListener(new View.OnFocusChangeListener() {
                @Override public void onFocusChange(View changed, boolean has) {
                    RexxHost.postNativeEvent(id + String.valueOf(FS) + "focus" + FS + (has ? "1" : "0"));
                }
            });
        } else if (name.equals("change") && v instanceof CompoundButton) {
            ((CompoundButton) v).setOnCheckedChangeListener(new CompoundButton.OnCheckedChangeListener() {
                @Override public void onCheckedChanged(CompoundButton box, boolean checked) {
                    if (quiet.get(id) == null) {      // the program's own view.check is not an event
                        RexxHost.postNativeEvent(id + String.valueOf(FS) + "change" + FS + (checked ? "1" : "0"));
                    }
                }
            });
        } else if (name.equals("change") && v instanceof SeekBar) {
            ((SeekBar) v).setOnSeekBarChangeListener(new SeekBar.OnSeekBarChangeListener() {
                @Override public void onProgressChanged(SeekBar bar, int value, boolean fromUser) {
                    if (fromUser) {
                        RexxHost.postNativeEvent(id + String.valueOf(FS) + "change" + FS + value);
                    }
                }
                @Override public void onStartTrackingTouch(SeekBar bar) { }
                @Override public void onStopTrackingTouch(SeekBar bar) {
                    RexxHost.postNativeEvent(id + String.valueOf(FS) + "release" + FS);
                }
            });
        } else if (name.equals("long") && v instanceof ListView) {
            final boolean table = tables.get(id) != null;     // a table's row 0 is its header
            ((ListView) v).setOnItemLongClickListener(new AdapterView.OnItemLongClickListener() {
                @Override public boolean onItemLongClick(AdapterView<?> list, View item, int position, long row) {
                    int line = table ? position : position + 1;
                    if (line > 0) {
                        RexxHost.postNativeEvent(id + String.valueOf(FS) + "long" + FS + line);
                    }
                    return true;
                }
            });
        } else if (name.equals("long")) {
            v.setOnLongClickListener(new View.OnLongClickListener() {
                @Override public boolean onLongClick(View pressed) {
                    RexxHost.postNativeEvent(id + String.valueOf(FS) + "long" + FS + "0");
                    return true;
                }
            });
        } else if (name.equals("select") && tables.get(id) != null) {
            ((ListView) v).setOnItemClickListener(new AdapterView.OnItemClickListener() {
                @Override public void onItemClick(AdapterView<?> list, View item, int position, long row) {
                    TableRows table = tables.get(id);
                    if (table == null || position < 1) {
                        return;
                    }
                    table.selected = position - 1;
                    table.notifyDataSetChanged();
                    RexxHost.postNativeEvent(id + String.valueOf(FS) + "select" + FS + position);
                }
            });
        } else if (name.equals("select") && v instanceof ListView) {
            ((ListView) v).setOnItemClickListener(new AdapterView.OnItemClickListener() {
                @Override public void onItemClick(AdapterView<?> list, View item, int position, long row) {
                    RexxHost.postNativeEvent(id + String.valueOf(FS) + "select" + FS + (position + 1));
                }
            });
        } else if (name.equals("select") && v instanceof Spinner) {
            // Android tells of a combo's selection whenever it lays the combo out, not only
            // when a finger chose.  The position the program knows is kept; only a change
            // from it is an event.  (0.1-dev12 forgot it after the first telling, and a
            // second one came through as "combo said 1".)
            quiet.put(id, ((Spinner) v).getSelectedItemPosition());
            ((Spinner) v).setOnItemSelectedListener(new AdapterView.OnItemSelectedListener() {
                @Override public void onItemSelected(AdapterView<?> spinner, View item, int position, long row) {
                    Integer known = quiet.get(id);
                    if (known == null || known < 0) {
                        // Before its first layout a combo has no selection (-1); the layout then
                        // takes the first item.  That is Android's doing, not a finger's.
                        // (0.1-dev13 reported it: "combo said 1" as nativekit.rex started.)
                        quiet.put(id, position);
                    } else if (known != position) {
                        quiet.put(id, position);
                        RexxHost.postNativeEvent(id + String.valueOf(FS) + "select" + FS + (position + 1));
                    }
                }
                @Override public void onNothingSelected(AdapterView<?> spinner) { }
            });
        } else if (name.equals("touch")) {
            // "down x y", "move x y x y ..." (every point Android gathered since the last), "up x y"; pixels.
            // "hold x y" (0.1-dev22): the finger has rested where it came down for Android's long-press time.
            final int slop = android.view.ViewConfiguration.get(activity).getScaledTouchSlop();
            final android.os.Handler timer = new android.os.Handler(android.os.Looper.getMainLooper());
            v.setOnTouchListener(new View.OnTouchListener() {
                private float downX, downY;
                private Runnable held;
                @Override public boolean onTouch(View touched, MotionEvent e) {
                    StringBuilder extra = new StringBuilder();
                    int action = e.getActionMasked();
                    if (held != null && (action == MotionEvent.ACTION_UP || action == MotionEvent.ACTION_CANCEL
                            || action == MotionEvent.ACTION_DOWN || (action == MotionEvent.ACTION_MOVE
                            && (Math.abs(e.getX() - downX) > slop || Math.abs(e.getY() - downY) > slop)))) {
                        timer.removeCallbacks(held);
                        held = null;
                    }
                    switch (action) {
                        case MotionEvent.ACTION_DOWN:
                            downX = e.getX(); downY = e.getY();
                            final String where = Math.round(downX) + " " + Math.round(downY);
                            held = new Runnable() {
                                @Override public void run() {
                                    held = null;
                                    RexxHost.postNativeEvent(id + String.valueOf(FS) + "touch" + FS + "hold " + where);
                                }
                            };
                            timer.postDelayed(held, android.view.ViewConfiguration.getLongPressTimeout());
                            touched.getParent().requestDisallowInterceptTouchEvent(true);
                            extra.append("down ").append(Math.round(e.getX())).append(' ').append(Math.round(e.getY()));
                            break;
                        case MotionEvent.ACTION_MOVE:
                            extra.append("move");
                            for (int h = 0; h < e.getHistorySize(); h++) {
                                extra.append(' ').append(Math.round(e.getHistoricalX(h))).append(' ').append(Math.round(e.getHistoricalY(h)));
                            }
                            extra.append(' ').append(Math.round(e.getX())).append(' ').append(Math.round(e.getY()));
                            break;
                        case MotionEvent.ACTION_UP:
                        case MotionEvent.ACTION_CANCEL:
                            extra.append("up ").append(Math.round(e.getX())).append(' ').append(Math.round(e.getY()));
                            break;
                        default:
                            return true;
                    }
                    RexxHost.postNativeEvent(id + String.valueOf(FS) + "touch" + FS + extra);
                    return true;
                }
            });
        } else if (name.equals("key")) {
            // "code character": Android's key code, and the character it makes or nothing
            v.setFocusable(true);
            v.setFocusableInTouchMode(true);
            v.setOnKeyListener(new View.OnKeyListener() {
                @Override public boolean onKey(View keyed, int code, KeyEvent e) {
                    if (e.getAction() != KeyEvent.ACTION_DOWN || code == KeyEvent.KEYCODE_BACK) {
                        return false;
                    }
                    int made = e.getUnicodeChar();
                    RexxHost.postNativeEvent(id + String.valueOf(FS) + "key" + FS + code + " "
                            + (made >= 32 ? new String(Character.toChars(made)) : ""));
                    return true;
                }
            });
        } else if (name.equals("change") && v instanceof TextView) {
            ((TextView) v).addTextChangedListener(new TextWatcher() {
                @Override public void beforeTextChanged(CharSequence s, int start, int count, int after) { }
                @Override public void onTextChanged(CharSequence s, int start, int before, int count) { }
                @Override public void afterTextChanged(Editable s) {
                    if (programText) {
                        return;
                    }
                    RexxHost.postNativeEvent(id + String.valueOf(FS) + "change" + FS + s);
                }
            });
        } else {
            throw new IllegalArgumentException("view " + id + " has no event called " + name);
        }
    }

    /** A menu that pops up at a view; its answer is the root's event "popup": the token, then the entry's number, 0 for none. */
    private void popup(int id, final String token, String[] f) {
        View anchor = views.get(id);
        if (anchor == null) {
            anchor = root;
        }
        android.widget.PopupMenu menu = new android.widget.PopupMenu(themed, anchor);
        for (int i = 3; i < f.length; i++) {
            menu.getMenu().add(0, i - 2, i - 2, field(f, i));
        }
        final boolean[] answered = {false};
        menu.setOnMenuItemClickListener(new android.widget.PopupMenu.OnMenuItemClickListener() {
            @Override public boolean onMenuItemClick(android.view.MenuItem item) {
                answered[0] = true;
                RexxHost.postNativeEvent("0" + FS + "popup" + FS + token + " " + item.getItemId());
                return true;
            }
        });
        menu.setOnDismissListener(new android.widget.PopupMenu.OnDismissListener() {
            @Override public void onDismiss(android.widget.PopupMenu dismissed) {
                if (!answered[0]) {
                    RexxHost.postNativeEvent("0" + FS + "popup" + FS + token + " 0");
                }
            }
        });
        menu.show();
    }

    /** A message box; its answer is the event "dialog" of the root: the token, then the button's number, 0 if dismissed. */
    private static int slopOf(View v) {
        return android.view.ViewConfiguration.get(v.getContext()).getScaledTouchSlop();
    }

    /** Brings a line of a list into view once the list is laid out: at the top, or no further than shows it whole. */
    private static void reveal(final ListView list, final int line, final boolean top) {
        list.post(new Runnable() {
            @Override public void run() {
                if (line < 0 || line >= list.getCount()) {
                    return;
                }
                int first = list.getFirstVisiblePosition();
                View there = list.getChildAt(line - first);
                if (top || list.getChildCount() == 0) {
                    list.setSelection(line);
                } else if (line < first || (there != null && there.getTop() < 0)) {
                    list.setSelection(line);
                } else if (there == null || there.getBottom() > list.getHeight()) {
                    int high = there != null ? there.getHeight() : list.getChildAt(list.getChildCount() - 1).getHeight();
                    list.setSelectionFromTop(line, Math.max(0, list.getHeight() - high));
                }
            }
        });
    }

    /* the colours of a box of three states, while it is neither on nor off */
    private final java.util.WeakHashMap<View, android.content.res.ColorStateList> tints = new java.util.WeakHashMap<>();

    /* what a program asked of an edit box: the filters are made from it again each time */
    private static final class EditRules {
        boolean upper, lower, readonly, quiet;
        int limit;
        android.text.method.KeyListener keys;    // the box's own, while it is read-only
        int inputType;
    }
    private final java.util.WeakHashMap<View, EditRules> editing = new java.util.WeakHashMap<>();

    private static int bytesBefore(String text, int at) {
        int end = Math.max(0, Math.min(at, text.length()));
        return text.substring(0, end).getBytes(java.nio.charset.StandardCharsets.UTF_8).length;
    }

    private static int charsBefore(String text, int bytes) {
        int at = 0, seen = 0;
        while (at < text.length()) {
            int point = text.codePointAt(at);
            seen += point < 0x80 ? 1 : point < 0x800 ? 2 : point < 0x10000 ? 3 : 4;
            if (seen > bytes) {
                break;
            }
            at += Character.charCount(point);
        }
        return at;
    }

    /**
     * A row picked up (the event "drag"): a finger that rests on a list for half a second takes
     * hold, and is then told as "down x y", "move x y ...", "up x y", in pixels, as "touch" of a
     * canvas is; the list neither scrolls nor answers it.  A finger that moves first scrolls the
     * list as ever.  True: the event is the drag's.
     */
    private final java.util.HashSet<Integer> dragWanted = new java.util.HashSet<>();
    private int dragOn;                 // the list that is dragged from now, or 0
    private Runnable dragStart;
    private float dragX, dragY;

    private boolean rowDrag(final int id, final ListView list, MotionEvent e) {
        if (!dragWanted.contains(id)) {
            return false;
        }
        int action = e.getActionMasked();
        if (action == MotionEvent.ACTION_DOWN) {
            dragOn = 0;
            dragX = e.getX();
            dragY = e.getY();
            if (dragStart != null) {
                list.removeCallbacks(dragStart);
            }
            final long when = e.getDownTime();
            dragStart = new Runnable() {
                @Override public void run() {
                    dragStart = null;
                    dragOn = id;
                    MotionEvent cancel = MotionEvent.obtain(when, android.os.SystemClock.uptimeMillis(),
                            MotionEvent.ACTION_CANCEL, dragX, dragY, 0);
                    list.onTouchEvent(cancel);        // (the list forgets the finger: no long press, no choice)
                    cancel.recycle();
                    if (list.getParent() != null) {
                        list.getParent().requestDisallowInterceptTouchEvent(true);
                    }
                    list.performHapticFeedback(android.view.HapticFeedbackConstants.LONG_PRESS);
                    RexxHost.postNativeEvent(id + String.valueOf(FS) + "drag" + FS + "down "
                            + Math.round(dragX) + " " + Math.round(dragY));
                }
            };
            // (a little before the list's own long press)
            list.postDelayed(dragStart, android.view.ViewConfiguration.getLongPressTimeout());
            return false;
        }
        boolean ends = action == MotionEvent.ACTION_UP || action == MotionEvent.ACTION_CANCEL;
        if (dragOn != id) {
            if (dragStart != null && (ends || Math.abs(e.getX() - dragX) > slopOf(list)
                    || Math.abs(e.getY() - dragY) > slopOf(list))) {
                list.removeCallbacks(dragStart);
                dragStart = null;
            }
            return false;
        }
        StringBuilder told = new StringBuilder(ends ? "up" : "move");
        if (!ends) {
            for (int h = 0; h < e.getHistorySize(); h++) {
                told.append(' ').append(Math.round(e.getHistoricalX(h))).append(' ').append(Math.round(e.getHistoricalY(h)));
            }
        }
        told.append(' ').append(Math.round(e.getX())).append(' ').append(Math.round(e.getY()));
        RexxHost.postNativeEvent(id + String.valueOf(FS) + "drag" + FS + told);
        if (ends) {
            dragOn = 0;
        }
        return true;
    }

    private int boxId(View box) {
        for (int i = 0; i < views.size(); i++) {
            if (views.valueAt(i) == box) {
                return views.keyAt(i);
            }
        }
        return 0;
    }

    private void editSetting(final View v, String what, String value) {
        if (!(v instanceof EditText)) {
            throw new IllegalArgumentException("not an edit box: " + what);
        }
        final EditText box = (EditText) v;
        EditRules rules = editing.get(v);
        if (rules == null) {
            rules = new EditRules();
            editing.put(v, rules);
        }
        final String[] words = value.trim().split(" ");
        switch (what) {
            case "password":
            case "number": {
                int type = InputType.TYPE_CLASS_TEXT;
                if (truth(value)) {
                    type = what.equals("number") ? InputType.TYPE_CLASS_NUMBER
                            : InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_VARIATION_PASSWORD;
                }
                Typeface face = box.getTypeface();
                box.setInputType(type);
                box.setTypeface(face);         // (Android gives a password another font)
                if (rules.readonly) {
                    rules.keys = box.getKeyListener();
                    rules.inputType = type;
                    box.setKeyListener(null);
                }
                return;
            }
            case "readonly":
                if (truth(value) == rules.readonly) {
                    return;
                }
                rules.readonly = truth(value);
                if (rules.readonly) {
                    rules.keys = box.getKeyListener();
                    rules.inputType = box.getInputType();
                    box.setKeyListener(null);
                } else {
                    box.setKeyListener(rules.keys);
                    box.setRawInputType(rules.inputType);
                }
                box.setShowSoftInputOnFocus(!rules.readonly);
                box.setTextColor(rules.readonly ? 0xFF555555 : 0xFF202020);
                return;
            case "wrap":
                box.setHorizontallyScrolling(!truth(value));
                return;
            case "quiet":
                rules.quiet = truth(value);
                return;
            case "enter": {
                // Enter, or the keyboard's own key for it, is told ("enter") and makes no new line
                final int id = boxId(box);
                if (!truth(value)) {
                    box.setOnEditorActionListener(null);
                    return;
                }
                box.setImeOptions(android.view.inputmethod.EditorInfo.IME_ACTION_GO);
                if ((box.getInputType() & InputType.TYPE_TEXT_FLAG_MULTI_LINE) != 0) {
                    // (the keyboard shows its action key for a text of several lines only so)
                    box.setRawInputType(box.getInputType() & ~InputType.TYPE_TEXT_FLAG_MULTI_LINE);
                }
                box.setOnEditorActionListener(new TextView.OnEditorActionListener() {
                    @Override public boolean onEditorAction(TextView t, int action, KeyEvent e) {
                        if (e == null || (e.getAction() == KeyEvent.ACTION_DOWN && e.getRepeatCount() == 0)) {
                            RexxHost.postNativeEvent(id + String.valueOf(FS) + "enter" + FS);
                        }
                        return true;
                    }
                });
                return;
            }
            case "upper":
                rules.upper = truth(value);
                break;
            case "lower":
                rules.lower = truth(value);
                break;
            case "limit":
                rules.limit = Integer.parseInt(words[0]);
                break;
            case "margins": {
                float density = activity.getResources().getDisplayMetrics().density;
                box.setPadding(Math.round(Integer.parseInt(words[0]) * density), box.getPaddingTop(),
                        Math.round(Integer.parseInt(words[1]) * density), box.getPaddingBottom());
                return;
            }
            case "selection": {
                String all = box.getText().toString();
                box.setSelection(charsBefore(all, Integer.parseInt(words[0])), charsBefore(all, Integer.parseInt(words[1])));
                return;
            }
            case "scroll":
                box.post(new Runnable() {           // (after the text is laid out)
                    @Override public void run() {
                        android.text.Layout lines = box.getLayout();
                        if (lines == null) {
                            return;
                        }
                        if (words[0].equals("caret")) {
                            box.bringPointIntoView(Math.max(0, box.getSelectionEnd()));
                            return;
                        }
                        int room = box.getHeight() - box.getTotalPaddingTop() - box.getTotalPaddingBottom();
                        int by = Integer.parseInt(words[1]);
                        int most = Math.max(0, lines.getHeight() - room);
                        int to;
                        if (words[0].equals("pages")) {
                            to = box.getScrollY() + by * room;
                        } else {
                            int line = lines.getLineForVertical(box.getScrollY()) + by;
                            to = lines.getLineTop(Math.max(0, Math.min(line, lines.getLineCount() - 1)));
                        }
                        box.scrollTo(box.getScrollX(), Math.max(0, Math.min(to, most)));
                    }
                });
                return;
            default:
                throw new IllegalArgumentException("view.edit does not know " + what);
        }
        java.util.ArrayList<android.text.InputFilter> filters = new java.util.ArrayList<>();
        if (rules.upper) {
            filters.add(new android.text.InputFilter.AllCaps());
        }
        if (rules.lower) {
            filters.add(new android.text.InputFilter() {
                @Override public CharSequence filter(CharSequence source, int start, int end, android.text.Spanned dest, int from, int to) {
                    String typed = source.subSequence(start, end).toString();
                    String low = typed.toLowerCase(java.util.Locale.ROOT);
                    return low.equals(typed) ? null : low;
                }
            });
        }
        if (rules.limit > 0) {
            filters.add(new android.text.InputFilter.LengthFilter(rules.limit));
        }
        box.setFilters(filters.toArray(new android.text.InputFilter[0]));
    }

    /** The start of a day written yyyy-mm-dd, in milliseconds; Long.MIN_VALUE when it is not one. */
    private static long dayStart(String day) {
        if (!day.matches("\\d{4}-\\d\\d-\\d\\d")) {
            return Long.MIN_VALUE;
        }
        return new java.util.GregorianCalendar(Integer.parseInt(day.substring(0, 4)),
                Integer.parseInt(day.substring(5, 7)) - 1, Integer.parseInt(day.substring(8))).getTimeInMillis();
    }

    private void dialog(final String token, String title, String text, String[] f) {
        AlertDialog.Builder box = new AlertDialog.Builder(activity);
        if (!title.isEmpty()) {
            box.setTitle(title);
        }
        if (!text.isEmpty()) {
            box.setMessage(text);
        }
        // a seventh field "=text": a line to change, told back after the button's number
        final EditText input = field(f, 7).startsWith("=") ? new EditText(activity) : null;
        if (input != null) {
            input.setSingleLine(true);
            input.setText(field(f, 7).substring(1));
            input.selectAll();
            box.setView(input);
        }
        final boolean[] answered = {false};
        DialogInterface.OnClickListener pressed = new DialogInterface.OnClickListener() {
            @Override public void onClick(DialogInterface d, int which) {
                answered[0] = true;
                int number = which == DialogInterface.BUTTON_POSITIVE ? 1 : which == DialogInterface.BUTTON_NEGATIVE ? 2 : 3;
                RexxHost.postNativeEvent("0" + FS + "dialog" + FS + token + " " + number
                        + (input == null ? "" : " " + input.getText()));
            }
        };
        box.setPositiveButton(field(f, 4).isEmpty() ? "OK" : field(f, 4), pressed);
        if (!field(f, 5).isEmpty()) {
            box.setNegativeButton(field(f, 5), pressed);
        }
        if (!field(f, 6).isEmpty()) {
            box.setNeutralButton(field(f, 6), pressed);
        }
        box.setOnDismissListener(new DialogInterface.OnDismissListener() {
            @Override public void onDismiss(DialogInterface d) {
                if (!answered[0]) {
                    RexxHost.postNativeEvent("0" + FS + "dialog" + FS + token + " 0");
                }
            }
        });
        box.show();
    }

    private String deviceInfo() {
        DisplayMetrics metrics = activity.getResources().getDisplayMetrics();
        java.util.Locale locale = activity.getResources().getConfiguration().getLocales().get(0);
        StringBuilder info = new StringBuilder();
        info.append("sdk=").append(Build.VERSION.SDK_INT).append('\n');
        info.append("release=").append(Build.VERSION.RELEASE).append('\n');
        try {
            info.append("appVersion=").append(activity.getPackageManager()
                    .getPackageInfo(activity.getPackageName(), 0).versionName).append('\n');
        } catch (android.content.pm.PackageManager.NameNotFoundException e) {
            info.append("appVersion=\n");
        }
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
