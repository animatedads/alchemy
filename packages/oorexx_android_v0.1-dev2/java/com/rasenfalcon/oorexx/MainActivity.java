/*
 * Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.
 * Made available under the Common Public License v1.0.
 * Architecture: Tom Dyer.  Coding: Claude (Fable 5.2).
 */
package com.rasenfalcon.oorexx;

import android.app.Activity;
import android.app.AlertDialog;
import android.content.DialogInterface;
import android.content.Intent;
import android.database.Cursor;
import android.graphics.Typeface;
import android.net.Uri;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.provider.OpenableColumns;
import android.text.InputType;
import android.view.Gravity;
import android.view.KeyEvent;
import android.view.Menu;
import android.view.MenuItem;
import android.view.View;
import android.view.ViewGroup.LayoutParams;
import android.view.inputmethod.EditorInfo;
import android.widget.Button;
import android.widget.EditText;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;
import android.widget.Toast;
import java.io.File;
import java.io.FileOutputStream;
import java.io.InputStream;
import java.io.OutputStream;
import java.util.Arrays;

/**
 * The console: an ordinary Android screen (action bar, scrolling text, an
 * input line and a Send button) with an ooRexx program behind it.  Every
 * step of start-up is written on the screen, so a failure names its step.
 */
public final class MainActivity extends Activity implements RexxHost.Listener {
    private static final int MAX_CHARS = 200000;
    private static final int MENU_HALT = 1, MENU_CLEAR = 2, MENU_RESTART = 3, MENU_OPEN = 4, MENU_SCRIPTS = 5,
            MENU_SELFTEST = 6;
    private static final int REQUEST_OPEN = 1;
    private static final long MAX_SCRIPT_BYTES = 5L * 1024 * 1024;
    private static final String HINT_CONSOLE = "Rexx instruction";
    private static final String HINT_PROGRAM = "Input for the running program";

    private final Handler ui = new Handler(Looper.getMainLooper());
    private final StringBuilder pending = new StringBuilder();
    private boolean flushPosted;
    private TextView output;
    private ScrollView scroll;
    private EditText input;
    private String home;
    // what the program last asked for: the console's prompt or its own PULL
    private volatile boolean consoleWaiting;
    // a script opened before the console was ready for it
    private volatile String pendingCall;

    @Override protected void onCreate(Bundle state) {
        super.onCreate(state);
        setTitle("ooRexx");

        int pad = (int) (8 * getResources().getDisplayMetrics().density);
        LinearLayout root = new LinearLayout(this);
        root.setOrientation(LinearLayout.VERTICAL);
        root.setFitsSystemWindows(true);

        output = new TextView(this);
        Typeface mono = monospace();
        output.setTypeface(mono);
        output.setTextSize(13);
        output.setTextIsSelectable(true);
        output.setPadding(pad, pad, pad, pad);
        scroll = new ScrollView(this);
        scroll.setFillViewport(true);
        scroll.addView(output, new LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.WRAP_CONTENT));
        root.addView(scroll, new LinearLayout.LayoutParams(LayoutParams.MATCH_PARENT, 0, 1f));

        LinearLayout row = new LinearLayout(this);
        row.setOrientation(LinearLayout.HORIZONTAL);
        row.setGravity(Gravity.CENTER_VERTICAL);
        row.setPadding(pad, 0, pad, pad);
        input = new EditText(this);
        input.setHint(HINT_CONSOLE);
        input.setSingleLine(true);
        input.setTypeface(mono);
        input.setInputType(InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_FLAG_NO_SUGGESTIONS
                | InputType.TYPE_TEXT_VARIATION_VISIBLE_PASSWORD);
        input.setImeOptions(EditorInfo.IME_ACTION_SEND);
        input.setOnEditorActionListener(new TextView.OnEditorActionListener() {
            @Override public boolean onEditorAction(TextView v, int action, KeyEvent event) {
                sendLine();
                return true;
            }
        });
        row.addView(input, new LinearLayout.LayoutParams(0, LayoutParams.WRAP_CONTENT, 1f));
        Button send = new Button(this);
        send.setText("Send");
        send.setOnClickListener(new View.OnClickListener() {
            @Override public void onClick(View v) { sendLine(); }
        });
        row.addView(send, new LinearLayout.LayoutParams(LayoutParams.WRAP_CONTENT, LayoutParams.WRAP_CONTENT));
        root.addView(row, new LinearLayout.LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.WRAP_CONTENT));
        setContentView(root);

        RexxHost.setListener(this);
        if (RexxHost.isRunning()) {
            // the screen was made again (rotation): the program is still there
            append("[screen restored; the program is still running]\n");
        } else {
            startUp();
        }
        openFromIntent(getIntent());
    }

    @Override protected void onNewIntent(Intent intent) {
        super.onNewIntent(intent);
        openFromIntent(intent);
    }

    /**
     * A font with every character the same width.  Some phones let the user
     * change the system font, and that changes Typeface.MONOSPACE with it,
     * so the font files Android itself ships are tried first.
     */
    private static Typeface monospace() {
        for (String name : new String[] {"DroidSansMono.ttf", "CutiveMono.ttf", "SourceCodePro-Regular.ttf"}) {
            File file = new File("/system/fonts", name);
            if (file.canRead()) {
                try {
                    return Typeface.createFromFile(file);
                } catch (RuntimeException e) {
                    // not a font this device can load: the next one
                }
            }
        }
        return Typeface.MONOSPACE;
    }

    /** Unpack, load, start: off the main thread, each step reported. */
    private void startUp() {
        new Thread(new Runnable() {
            @Override public void run() {
                try {
                    append("[1/3] unpacking the ooRexx files and building the startup image\n");
                    long version = getPackageManager().getPackageInfo(getPackageName(), 0).lastUpdateTime;
                    home = Assets.unpack(MainActivity.this, version);
                    append("[2/3] loading the interpreter\n");
                    String problem = RexxHost.prepare(home);
                    if (!problem.isEmpty()) {
                        append("STOPPED at step 2: " + problem + "\n");
                        return;
                    }
                    append("[3/3] starting console.rex\n");
                    if (!RexxHost.start("console.rex")) {
                        append("STOPPED at step 3: a program is already running\n");
                    }
                } catch (Throwable t) {
                    append("STOPPED: " + t + "\n");
                }
            }
        }, "startup").start();
    }

    private void sendLine() {
        String line = input.getText().toString();
        input.setText("");
        // ">" is a line for the console, "?" a line a program asked for
        append((consoleWaiting ? "> " : "? ") + line + "\n");
        if (RexxHost.isRunning()) {
            RexxHost.send(line);
        } else {
            append("[no program is running: use Restart in the menu]\n");
        }
    }

    // ---- RexxHost.Listener (interpreter threads) ----

    @Override public void output(String line, boolean trace) {
        append(line + "\n");
    }

    @Override public void ended(String program, int rc) {
        append("[" + program + " ended, rc " + rc + "]\n");
        showWaiting(true);
    }

    @Override public void waiting(boolean console) {
        showWaiting(console);
        if (console) {
            String call = pendingCall;
            if (call != null) {
                pendingCall = null;
                append("> " + call + "\n");
                RexxHost.send(call);
            }
        }
    }

    private void showWaiting(final boolean console) {
        consoleWaiting = console;
        ui.post(new Runnable() {
            @Override public void run() { input.setHint(console ? HINT_CONSOLE : HINT_PROGRAM); }
        });
    }

    /** ADDRESS ANDROID: toast TEXT, title TEXT.  Anything else is refused. */
    @Override public int command(String command, StringBuilder reply) {
        int space = command.indexOf(' ');
        final String verb = (space < 0 ? command : command.substring(0, space)).toLowerCase();
        final String rest = space < 0 ? "" : command.substring(space + 1).trim();
        if (verb.equals("toast")) {
            ui.post(new Runnable() {
                @Override public void run() { Toast.makeText(MainActivity.this, rest, Toast.LENGTH_SHORT).show(); }
            });
            return 0;
        }
        if (verb.equals("title")) {
            ui.post(new Runnable() {
                @Override public void run() { setTitle(rest.isEmpty() ? "ooRexx" : rest); }
            });
            return 0;
        }
        reply.append("unknown command: ").append(verb);
        return -3;
    }

    // ---- scripts ----

    private File scriptsDir() {
        return new File(new File(getFilesDir(), "rexx"), "scripts");
    }

    /** A script opened from another app (a file manager's "open with"). */
    private void openFromIntent(Intent intent) {
        if (intent != null && Intent.ACTION_VIEW.equals(intent.getAction()) && intent.getData() != null) {
            Uri uri = intent.getData();
            intent.setData(null);       // not again when the screen is made again
            importAndRun(uri);
        }
    }

    @Override protected void onActivityResult(int request, int result, Intent data) {
        super.onActivityResult(request, result, data);
        if (request == REQUEST_OPEN && result == RESULT_OK && data != null && data.getData() != null) {
            importAndRun(data.getData());
        }
    }

    /** Copies the chosen file into the app's scripts folder, then runs it. */
    private void importAndRun(final Uri uri) {
        new Thread(new Runnable() {
            @Override public void run() {
                try {
                    String name = safeName(displayName(uri));
                    File dir = scriptsDir();
                    dir.mkdirs();
                    File target = new File(dir, name);
                    long total = 0;
                    try (InputStream in = getContentResolver().openInputStream(uri);
                         OutputStream out = new FileOutputStream(target)) {
                        if (in == null) {
                            throw new java.io.IOException("the file cannot be read");
                        }
                        byte[] buffer = new byte[65536];
                        int n;
                        while ((n = in.read(buffer)) > 0) {
                            total += n;
                            if (total > MAX_SCRIPT_BYTES) {
                                throw new java.io.IOException("larger than 5 MB: not a script");
                            }
                            out.write(buffer, 0, n);
                        }
                    }
                    append("[opened " + name + ", " + total + " bytes]\n");
                    runScript(name);
                } catch (Throwable t) {
                    append("[could not open the script: " + t + "]\n");
                }
            }
        }, "open").start();
    }

    private String displayName(Uri uri) {
        String name = null;
        try (Cursor cursor = getContentResolver().query(uri, new String[] {OpenableColumns.DISPLAY_NAME},
                null, null, null)) {
            if (cursor != null && cursor.moveToFirst()) {
                name = cursor.getString(0);
            }
        } catch (RuntimeException e) {
            // a provider that does not answer: the address's last part will do
        }
        if (name == null || name.isEmpty()) {
            name = uri.getLastPathSegment();
        }
        return name == null ? "script.rex" : name;
    }

    /** Letters, digits, dot, dash and underscore only: the name goes into a Rexx string. */
    private static String safeName(String name) {
        int slash = Math.max(name.lastIndexOf('/'), name.lastIndexOf(':'));
        String base = name.substring(slash + 1).replaceAll("[^A-Za-z0-9._-]", "_");
        if (base.isEmpty() || base.startsWith(".")) {
            base = "script" + base;
        }
        return base;
    }

    /** Has the console call the script; it is run inside the console's session. */
    private void runScript(String name) {
        String call = "call '" + new File(scriptsDir(), name).getPath() + "'";
        if (RexxHost.isAtConsolePrompt()) {
            append("> " + call + "\n");
            RexxHost.send(call);
        } else if (RexxHost.isRunning()) {
            append("[a program is running: Halt it, then pick " + name + " from Scripts]\n");
        } else {
            // the console is not up yet (the app was opened with the script)
            pendingCall = call;
            if (home != null && RexxHost.start("console.rex")) {
                append("[console.rex started]\n");
            }
        }
    }

    private void chooseScript() {
        final String[] names = scriptsDir().list();
        if (names == null || names.length == 0) {
            append("[no scripts yet: use Open script]\n");
            return;
        }
        Arrays.sort(names);
        new AlertDialog.Builder(this).setTitle("Run a script").setItems(names, new DialogInterface.OnClickListener() {
            @Override public void onClick(DialogInterface dialog, int which) { runScript(names[which]); }
        }).show();
    }

    private void runConsoleLine(String line) {
        if (RexxHost.isAtConsolePrompt()) {
            append("> " + line + "\n");
            RexxHost.send(line);
        } else {
            append("[the console is not at its prompt]\n");
        }
    }

    /** Collects text from any thread; the screen is updated once per turn. */
    private void append(String text) {
        synchronized (pending) {
            pending.append(text);
            if (flushPosted) {
                return;
            }
            flushPosted = true;
        }
        ui.post(new Runnable() {
            @Override public void run() {
                String text;
                synchronized (pending) {
                    text = pending.toString();
                    pending.setLength(0);
                    flushPosted = false;
                }
                output.append(text);
                CharSequence all = output.getText();
                if (all.length() > MAX_CHARS) {
                    output.setText(all.subSequence(all.length() - MAX_CHARS / 2, all.length()));
                }
                scroll.post(new Runnable() {
                    @Override public void run() { scroll.fullScroll(View.FOCUS_DOWN); }
                });
            }
        });
    }

    @Override public boolean onCreateOptionsMenu(Menu menu) {
        menu.add(0, MENU_HALT, 0, "Halt").setShowAsAction(MenuItem.SHOW_AS_ACTION_IF_ROOM);
        menu.add(0, MENU_OPEN, 1, "Open script\u2026");
        menu.add(0, MENU_SCRIPTS, 2, "Scripts\u2026");
        menu.add(0, MENU_SELFTEST, 3, "Self-test");
        menu.add(0, MENU_CLEAR, 4, "Clear");
        menu.add(0, MENU_RESTART, 5, "Restart");
        return true;
    }

    @Override public boolean onOptionsItemSelected(MenuItem item) {
        switch (item.getItemId()) {
            case MENU_HALT:
                if (!RexxHost.halt()) {
                    append("[nothing is running]\n");
                }
                return true;
            case MENU_OPEN: {
                Intent pick = new Intent(Intent.ACTION_OPEN_DOCUMENT);
                pick.addCategory(Intent.CATEGORY_OPENABLE);
                pick.setType("*/*");        // .rex has no registered type
                startActivityForResult(pick, REQUEST_OPEN);
                return true;
            }
            case MENU_SCRIPTS:
                chooseScript();
                return true;
            case MENU_SELFTEST:
                runConsoleLine("call 'selftest.rex'");
                return true;
            case MENU_CLEAR:
                output.setText("");
                return true;
            case MENU_RESTART:
                if (RexxHost.isAtConsolePrompt()) {
                    append("[the console is already running]\n");
                } else if (RexxHost.isRunning()) {
                    append("[a program is running: Halt it first]\n");
                } else if (home != null && RexxHost.start("console.rex")) {
                    append("[console.rex started]\n");
                } else {
                    startUp();
                }
                return true;
            default:
                return super.onOptionsItemSelected(item);
        }
    }
}
