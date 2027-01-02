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
import android.webkit.JavascriptInterface;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import android.widget.Button;
import android.widget.EditText;
import android.widget.FrameLayout;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;
import android.widget.Toast;
import java.io.File;
import java.io.FileOutputStream;
import java.io.InputStream;
import java.io.OutputStream;
import java.util.Arrays;
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.TimeUnit;

/**
 * The console: an ordinary Android screen (action bar, scrolling text, an
 * input line and a Send button) with an ooRexx program behind it.  Every
 * step of start-up is written on the screen, so a failure names its step.
 */
public final class MainActivity extends Activity implements RexxHost.Listener, NativeViews.Host {
    private static final int MAX_CHARS = 200000;
    private static final int MENU_HALT = 1, MENU_CLEAR = 2, MENU_RESTART = 3, MENU_OPEN = 4, MENU_SCRIPTS = 5,
            MENU_SELFTEST = 6, MENU_VIEW = 7, MENU_SAMPLES = 8, MENU_APPS = 9, MENU_KEYBOARD = 10, MENU_NATIVE = 11;
    private static final String CONSOLE = "console.rex";
    private static final String PAGE = "file:///android_asset/web/ood.html";
    private static final int REQUEST_OPEN = 1, REQUEST_PICK = 2, REQUEST_INTENT = 3, REQUEST_ACCESS = 4;
    private String accessToken;          // the program's question for a permission, while it is on the screen
    // the token of the program's own intent (.Android~intentForResult), while the other app is up
    private String intentToken;
    // intents that reach the app (.Intent~register): whether a program takes them, and the last one none took
    private boolean intentsWanted;
    private String waitingIntent;
    // the token of the program's own file request (.Android~pickFile), while Android's picker is up
    private String pickToken;
    // ooDialog's dialogs in native views (oodnative.cls) in place of the web view: a trial, off at first
    private boolean nativeDialogs;
    // the running program's own menu entries (.Android~menu); their ids start at MENU_PROGRAM
    private static final int MENU_PROGRAM = 1000;
    private String[] programMenu = new String[0];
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
    // programs waiting to be started, each {program, directory, argument}: an
    // application is the main program, so the console ends first and comes back after
    private final java.util.ArrayDeque<String[]> runQueue = new java.util.ArrayDeque<>();
    // the web view ooDialog's dialogs are drawn in, and the console beside it
    private OodWebView web;
    // The keyboard on the Dialogs tab (Tom Dyer, 31 Dec 2026): kept on screen where
    // it can be, and the page keeps the size it has with the keyboard up, so a
    // dialog does not jump when the keyboard comes or goes.
    private FrameLayout frame;
    private boolean keepKeyboard = true;
    private final int[] fullHeight = new int[2];        // the frame without a keyboard: portrait, landscape
    private final int[] keyboardHeight = new int[2];    // as last seen: portrait, landscape
    private long keyboardAsked;
    private View consoleView;
    private final CountDownLatch pageLoaded = new CountDownLatch(1);
    private volatile boolean webShown;
    // the tabs: the console is always one of them, whatever else is shown
    private TextView consoleTab;
    // the one display beside the console: the web view (WASM's page) or the native views, by the mode
    private TextView displayTab;
    private boolean displayNative;
    private TextView titleView;
    // native views made from Rexx (.Android), on their own tab
    private FrameLayout nativeRoot;
    private NativeViews nativeViews;
    private volatile boolean nativeShown;

    // An app of its own (0.1-dev63; tools/makeapp.rex): one .rxa inside the APK, started at once in
    // native views.  Its user never meets ooRexx: no console, no tabs, no menu (Tom Dyer, 1 Jan 2027).
    private boolean alone;
    private String aloneName = "";
    private View curtain;                    // what is seen until the program's first dialog
    private volatile String fault = "";      // the last error line the interpreter wrote
    private java.io.Writer log;

    private void readAlone() {
        try {
            Bundle said = getPackageManager().getApplicationInfo(getPackageName(), android.content.pm.PackageManager.GET_META_DATA).metaData;
            alone = said != null && said.getBoolean("com.rasenfalcon.oorexx.ALONE", false);
            aloneName = String.valueOf(getApplicationInfo().loadLabel(getPackageManager()));
        } catch (android.content.pm.PackageManager.NameNotFoundException e) {
            alone = false;
        }
    }

    /** The program's own .rxa, unpacked when the app is new or was updated, then started. */
    private void startAlone(long version) throws java.io.IOException {
        android.content.SharedPreferences saved = getPreferences(MODE_PRIVATE);
        String known = saved.getString("aloneMain", "");
        if (saved.getLong("aloneVersion", 0) != version || !new File(known).isFile()) {
            try (InputStream in = getAssets().open("app/app.rxa")) {
                String[] start = unpackRxa(in);
                saved.edit().putLong("aloneVersion", version).putString("aloneMain", start[0])
                        .putString("aloneDir", start[1]).putString("aloneArgument", start[2]).commit();
            }
        }
        String main = saved.getString("aloneMain", ""), dir = saved.getString("aloneDir", ""), argument = saved.getString("aloneArgument", "");
        if (new File(dir, "crypto.cls").isFile()) {
            // it brings the estate's crypto.cls: started with the native library under it (0.1-dev68)
            argument = main + "\t" + argument;
            main = "cryptostart.rex";
        }
        RexxHost.start(main, dir, argument);
    }

    /** One plain sentence, and the way to the whole story. */
    private void stoppedByFault() {
        ui.post(new Runnable() {
            @Override public void run() {
                if (isFinishing()) {
                    return;
                }
                new AlertDialog.Builder(MainActivity.this).setTitle(aloneName)
                        .setMessage(aloneName + " has stopped because of a fault. What you saved before is kept.")
                        .setCancelable(false)
                        .setPositiveButton("Close", new DialogInterface.OnClickListener() {
                            @Override public void onClick(DialogInterface dialog, int which) { finishAndRemoveTask(); }
                        })
                        .setNeutralButton("Copy the details", new DialogInterface.OnClickListener() {
                            @Override public void onClick(DialogInterface dialog, int which) {
                                ((android.content.ClipboardManager) getSystemService(CLIPBOARD_SERVICE)).setPrimaryClip(
                                        android.content.ClipData.newPlainText(aloneName, logTail()));
                                finishAndRemoveTask();
                            }
                        }).show();
            }
        });
    }

    private File logFile() { return new File(getFilesDir(), "console.txt"); }

    /** What the program says, and what the interpreter says of it: a file of at most about 1 MB, and the one before it. */
    private void keep(String text) {
        synchronized (pending) {
            try {
                if (log != null && logFile().length() > 1000000) {
                    log.close();
                    log = null;
                    logFile().renameTo(new File(getFilesDir(), "console-before.txt"));
                }
                if (log == null) {
                    log = new java.io.OutputStreamWriter(new FileOutputStream(logFile(), true), "UTF-8");
                }
                log.write(text);
                log.flush();
            } catch (java.io.IOException e) {
                // no log: the program goes on
            }
        }
    }

    private String logTail() {
        try (java.io.RandomAccessFile file = new java.io.RandomAccessFile(logFile(), "r")) {
            byte[] bytes = new byte[(int) Math.min(6000, file.length())];
            file.seek(file.length() - bytes.length);
            file.readFully(bytes);
            return new String(bytes, "UTF-8");
        } catch (java.io.IOException e) {
            return fault;
        }
    }

    /** Main thread: no dialog for a moment, as while the program works between two: the name and the turning wheel. */
    private void curtainFor(int views) {
        if (views > 0) {
            curtain.setVisibility(View.GONE);
        } else if (curtain.getVisibility() != View.VISIBLE) {
            ui.postDelayed(new Runnable() {
                @Override public void run() {
                    if (nativeViews.count() == 0 && !isFinishing()) {
                        curtain.setVisibility(View.VISIBLE);
                    }
                }
            }, 400);
        }
    }

    private View makeCurtain() {
        LinearLayout box = new LinearLayout(this);
        box.setOrientation(LinearLayout.VERTICAL);
        box.setGravity(Gravity.CENTER);
        box.setBackgroundColor(0xFFFAFAFA);
        android.widget.ImageView icon = new android.widget.ImageView(this);
        icon.setImageDrawable(getApplicationInfo().loadIcon(getPackageManager()));
        int side = (int) (96 * getResources().getDisplayMetrics().density);
        box.addView(icon, new LinearLayout.LayoutParams(side, side));
        TextView name = new TextView(this);
        name.setText(aloneName);
        name.setTextColor(0xFF202020);
        name.setTextSize(22);
        name.setGravity(Gravity.CENTER);
        name.setPadding(0, side / 6, 0, side / 4);
        box.addView(name);
        box.addView(new android.widget.ProgressBar(this));
        return box;
    }

    @Override protected void onCreate(Bundle state) {
        super.onCreate(state);
        readAlone();
        setTitle(alone ? aloneName : "ooRexx");

        int pad = (int) (8 * getResources().getDisplayMetrics().density);
        LinearLayout root = new LinearLayout(this);
        root.setOrientation(LinearLayout.VERTICAL);
        root.setFitsSystemWindows(true);

        output = new TextView(this);
        output.setTextColor(0xFFECEFF1);      // (said, not left to the theme: a phone's own theme can have it dark on this dark ground)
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
        input.setTextColor(0xFFECEFF1);
        input.setHintTextColor(0xFF90A4AE);
        input.setBackgroundTintList(android.content.res.ColorStateList.valueOf(0xFF90A4AE));
        input.setHint(HINT_CONSOLE);
        input.setSingleLine(true);
        input.setTypeface(mono);
        input.setInputType(InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_FLAG_NO_SUGGESTIONS
                | InputType.TYPE_TEXT_VARIATION_VISIBLE_PASSWORD);
        input.setImeOptions(EditorInfo.IME_ACTION_SEND);
        input.setOnEditorActionListener(new TextView.OnEditorActionListener() {
            @Override public boolean onEditorAction(TextView v, int action, KeyEvent event) {
                if (event != null && (event.getAction() != KeyEvent.ACTION_DOWN || event.getRepeatCount() > 0)) {
                    return true;        // (a real keyboard's Enter is told twice, down and up: one line, not two)
                }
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
        consoleView = root;
        android.content.SharedPreferences saved = getPreferences(MODE_PRIVATE);
        keepKeyboard = saved.getBoolean("keepKeyboard", true);
        nativeDialogs = alone || saved.getBoolean("nativeDialogs", false);
        applyRenderer();
        keyboardHeight[0] = saved.getInt("keyboardPortrait", 0);
        keyboardHeight[1] = saved.getInt("keyboardLandscape", 0);
        web = new OodWebView(this);
        web.keepKeyboard = keepKeyboard;
        web.setFocusable(true);
        web.setFocusableInTouchMode(true);
        web.getSettings().setJavaScriptEnabled(true);
        web.getSettings().setDomStorageEnabled(true);
        // two fingers magnify and move the page; a big dialog on a small screen is too small to work otherwise
        web.getSettings().setSupportZoom(true);
        web.getSettings().setBuiltInZoomControls(true);
        web.getSettings().setDisplayZoomControls(false);
        web.getSettings().setAllowFileAccess(true);       // the page is one of the app's own assets
        web.addJavascriptInterface(new PageEvents(), "AndroidOod");
        web.setWebViewClient(new WebViewClient() {
            @Override public void onPageFinished(WebView view, String url) { pageLoaded.countDown(); }
        });
        web.setVisibility(View.GONE);
        if (!alone) {                  // (an app of its own has no page: its dialogs are native views)
            web.loadUrl(PAGE);
        }
        root.setFitsSystemWindows(false);
        frame = new FrameLayout(this);
        frame.setBackgroundColor(0xFF263238);
        frame.addOnLayoutChangeListener(new View.OnLayoutChangeListener() {
            @Override public void onLayoutChange(View v, int l, int t, int r, int b, int ol, int ot, int or, int ob) {
                if (b - t != ob - ot || r - l != or - ol) {
                    frameResized(b - t);
                }
            }
        });
        frame.addView(root, new FrameLayout.LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.MATCH_PARENT));
        frame.addView(web, new FrameLayout.LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.MATCH_PARENT));
        nativeRoot = new FrameLayout(this);
        nativeRoot.setVisibility(View.GONE);
        frame.addView(nativeRoot, new FrameLayout.LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.MATCH_PARENT));
        nativeViews = new NativeViews(this, nativeRoot, this);
        nativeRoot.addOnLayoutChangeListener(new View.OnLayoutChangeListener() {
            @Override public void onLayoutChange(View v, int l, int t, int r, int b, int ol, int ot, int or, int ob) {
                if ((b - t != ob - ot || r - l != or - ol) && nativeViews.count() > 0) {
                    nativeViews.rootResized(r - l, b - t);
                }
            }
        });

        // Design rule (Tom Dyer, 30 Dec 2026): the console is always there.  Each
        // display is a tab beside it; none of them takes the screen away from it.
        // (Tom Dyer, 31 Dec 2026, 0.1-dev23): the modes are on the menu line, not on a line of
        // their own, to leave the room to the program; and there are two of them: the console,
        // and one display, which is the web view (WASM's page) or the native views by the mode chosen.
        LinearLayout tabs = new LinearLayout(this);
        tabs.setOrientation(LinearLayout.HORIZONTAL);
        tabs.setGravity(Gravity.CENTER_VERTICAL);
        titleView = new TextView(this);
        titleView.setText("ooRexx");
        titleView.setTextColor(0xFFFFFFFF);
        titleView.setTextSize(16);
        titleView.setSingleLine(true);
        titleView.setEllipsize(android.text.TextUtils.TruncateAt.END);
        displayNative = nativeDialogs;
        consoleTab = makeTab("Console", 0);
        displayTab = makeTab("WASM", 1);
        tabs.addView(titleView, new LinearLayout.LayoutParams(0, LayoutParams.WRAP_CONTENT, 1f));
        tabs.addView(consoleTab, new LinearLayout.LayoutParams(LayoutParams.WRAP_CONTENT, LayoutParams.MATCH_PARENT));
        tabs.addView(displayTab, new LinearLayout.LayoutParams(LayoutParams.WRAP_CONTENT, LayoutParams.MATCH_PARENT));
        android.app.ActionBar bar = getActionBar();
        if (bar != null) {
            bar.setDisplayShowTitleEnabled(false);
            bar.setDisplayShowHomeEnabled(false);
            bar.setDisplayShowCustomEnabled(true);
            bar.setCustomView(tabs, new android.app.ActionBar.LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.MATCH_PARENT));
        }

        LinearLayout screen = new LinearLayout(this);
        screen.setOrientation(LinearLayout.VERTICAL);
        screen.setFitsSystemWindows(true);
        if (bar == null && !alone) {   // (no menu line on this device: the modes keep a line of their own)
            tabs.setBackgroundColor(0xFF263238);
            screen.addView(tabs, new LinearLayout.LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.WRAP_CONTENT));
        }
        screen.addView(frame, new LinearLayout.LayoutParams(LayoutParams.MATCH_PARENT, 0, 1f));
        setContentView(screen);
        paintTabs();
        if (alone) {
            curtain = makeCurtain();
            frame.addView(curtain, new FrameLayout.LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.MATCH_PARENT));
            if (RexxHost.isRunning()) {
                curtain.setVisibility(View.GONE);
            }
        }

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
                        if (alone) {
                            stoppedByFault();
                        }
                        return;
                    }
                    if (alone) {
                        startAlone(version);
                        return;
                    }
                    boolean waits;
                    synchronized (runQueue) {
                        waits = !runQueue.isEmpty();
                    }
                    if (waits) {            // the app was opened with an application (0.1-dev60; it crashed here before)
                        append("[3/3] starting what was opened\n");
                        startNext(CONSOLE);
                        return;
                    }
                    append("[3/3] starting console.rex\n");
                    if (!RexxHost.start("console.rex")) {
                        append("STOPPED at step 3: a program is already running\n");
                    }
                } catch (Throwable t) {
                    append("STOPPED: " + t + "\n");
                    if (alone) {
                        stoppedByFault();
                    }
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
        if (trace && line.startsWith("Error ")) {
            fault = line;
        }
        append(line + "\n");
    }

    @Override public void ended(String program, int rc) {
        append("[" + new File(program).getName() + " ended, rc " + rc + "]\n");
        showWaiting(true);
        if (alone) {                   // the program is the app: they end together
            final boolean broke = rc != 0 && !fault.isEmpty();
            ui.post(new Runnable() {
                @Override public void run() {
                    nativeViews.clear();
                    if (broke) {
                        stoppedByFault();
                    } else {
                        finishAndRemoveTask();
                    }
                }
            });
            return;
        }
        final String ended = program;
        ui.post(new Runnable() {
            @Override public void run() {
                nativeViews.clear();       // a program's views go with it, before the next program starts
                showTab(0);
                startNext(ended);
            }
        });
    }

    @Override public void waiting(boolean console) {
        showWaiting(console);
        if (alone) {                   // (it has no console to be asked in: a PULL is answered with an empty line)
            RexxHost.send("");
            return;
        }
        if (console) {
            backToConsoleIfNoDialogs();
            String call = pendingCall;
            if (call != null) {
                pendingCall = null;
                append("> " + call + "\n");
                RexxHost.send(call);
                return;
            }
            boolean waits;
            synchronized (runQueue) {
                waits = !runQueue.isEmpty();
            }
            if (waits) {                    // opened while the console was starting: it ends, and that starts
                append("> exit\n");
                RexxHost.send("exit");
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
                @Override public void run() { setTitle(rest.isEmpty() ? "ooRexx" : rest); titleView.setText(rest.isEmpty() ? "ooRexx" : rest); }
            });
            return 0;
        }
        reply.append("unknown command: ").append(verb);
        return -3;
    }

    // ---- the web view (ooDialog) ----

    /** The page's events: each record goes to the interpreter's queue. */
    private static final class PageEvents {
        @JavascriptInterface public void event(String record) { RexxHost.postWebEvent(record); }
    }

    /**
     * JavaScript from the interpreter's thread.  The web view runs it on the
     * main thread and answers there; this thread waits for the answer.  The
     * main thread never waits for Rexx.
     */
    @Override public String webEval(final String script) {
        try {
            if (!pageLoaded.await(15, TimeUnit.SECONDS)) {
                return "-the page did not load";
            }
            final String[] value = new String[1];
            final CountDownLatch done = new CountDownLatch(1);
            ui.post(new Runnable() {
                @Override public void run() {
                    // a dialog or a message box is being made or shown: bring the page to the front
                    // (not on every call, so the console can be looked at while a dialog is open)
                    final boolean appears = script.startsWith("__oodAndroid.call(\"CREATE\"")
                            || script.startsWith("__oodAndroid.call(\"SHOW\"") || script.startsWith("__oodAndroid.call(\"MSGBOX\"");
                    final boolean changes = appears || script.startsWith("__oodAndroid.call(\"DESTROY\"");
                    if (appears) {
                        showWeb(true);
                    }
                    web.evaluateJavascript(script, new android.webkit.ValueCallback<String>() {
                        @Override public void onReceiveValue(String json) {
                            value[0] = json;
                            done.countDown();
                            if (changes) {
                                countDialogs();
                            }
                        }
                    });
                }
            });
            if (!done.await(60, TimeUnit.SECONDS)) {
                return "-no answer in 60 seconds";
            }
            // the value comes as JSON text: a string in quotes, or null
            String json = value[0];
            if (json == null || json.equals("null") || json.equals("undefined")) {
                return "+";
            }
            Object decoded = new org.json.JSONTokener(json).nextValue();
            return "+" + String.valueOf(decoded);
        } catch (InterruptedException e) {
            return "-interrupted";
        } catch (org.json.JSONException e) {
            return "-the answer was not understood: " + e.getMessage();
        }
    }

    private TextView makeTab(String label, final int which) {
        TextView tab = new TextView(this);
        int pad = (int) (12 * getResources().getDisplayMetrics().density);
        tab.setText(label);
        tab.setGravity(Gravity.CENTER);
        tab.setPadding(pad, pad, pad, pad);
        tab.setTextSize(14);
        tab.setAllCaps(true);
        tab.setClickable(true);
        tab.setOnClickListener(new View.OnClickListener() {
            @Override public void onClick(View v) { showTab(which == 0 ? 0 : displayNative ? 2 : 1); }
        });
        return tab;
    }

    private void paintTab(TextView tab, boolean shown) {
        tab.setTextColor(shown ? 0xFFFFFFFF : 0xFF90A4AE);
        tab.setBackgroundColor(shown ? 0xFF37474F : 0x00000000);
        tab.setTypeface(null, shown ? Typeface.BOLD : Typeface.NORMAL);
    }

    /** The tab that is shown is bright; the others are dim. */
    private void paintTabs() {
        paintTab(consoleTab, !webShown && !nativeShown);
        displayTab.setText(displayNative ? "Native" : "WASM");
        paintTab(displayTab, webShown || nativeShown);
    }

    /** Main thread: 0 the console, 1 the dialogs page, 2 the native views. */
    private void showTab(int which) {
        if (alone) {
            which = 2;
            if (curtain != null && nativeViews != null && nativeViews.count() > 0) {
                curtain.setVisibility(View.GONE);
            }
        }
        webShown = which == 1;
        nativeShown = which == 2;
        if (which != 0) {              // (the display is what a program last showed, or what the mode says)
            displayNative = which == 2;
        }
        consoleView.setVisibility(which == 0 ? View.VISIBLE : View.GONE);
        web.setVisibility(which == 1 ? View.VISIBLE : View.GONE);
        nativeRoot.setVisibility(which == 2 ? View.VISIBLE : View.GONE);
        paintTabs();
        if (which == 1 && keepKeyboard) {
            askForKeyboard(0);
        } else if (which == 2) {
            keyboard().hideSoftInputFromWindow(frame.getWindowToken(), 0);
        }
    }

    // ---- the keyboard on the Dialogs tab ----

    private android.view.inputmethod.InputMethodManager keyboard() {
        return (android.view.inputmethod.InputMethodManager) getSystemService(INPUT_METHOD_SERVICE);
    }

    private int turned() {
        return getResources().getConfiguration().orientation == android.content.res.Configuration.ORIENTATION_LANDSCAPE ? 1 : 0;
    }

    /** Main thread: the keyboard is asked to show for the page, now or shortly. */
    private void askForKeyboard(long delay) {
        keyboardAsked = android.os.SystemClock.uptimeMillis();
        ui.postDelayed(new Runnable() {
            @Override public void run() {
                if (webShown && keepKeyboard) {
                    web.requestFocus();
                    keyboard().showSoftInput(web, 0);
                }
            }
        }, delay);
    }

    /**
     * Main thread: the frame under the tabs has a new height (the window is
     * resized for the keyboard).  The tallest height seen is the frame without
     * a keyboard; a height well under it is the frame with one, and the
     * difference is remembered as the keyboard's height.
     */
    private void frameResized(int height) {
        int o = turned();
        int slack = (int) (120 * getResources().getDisplayMetrics().density);
        if (height > fullHeight[o]) {
            fullHeight[o] = height;
        }
        int gone = fullHeight[o] - height;
        if (gone > slack && gone != keyboardHeight[o]) {
            keyboardHeight[o] = gone;
            getPreferences(MODE_PRIVATE).edit().putInt(o == 0 ? "keyboardPortrait" : "keyboardLandscape", gone).apply();
        }
        ui.post(new Runnable() {
            @Override public void run() { sizePage(); }
        });
        // the page took the keyboard away (the focus left a text field): ask for it back, not in a loop
        if (gone <= slack && webShown && keepKeyboard && keyboardHeight[o] > 0
                && android.os.SystemClock.uptimeMillis() - keyboardAsked > 1500) {
            askForKeyboard(200);
        }
    }

    /** Main thread: the page has the height the frame has with the keyboard up, whether it is up or not. */
    private void sizePage() {
        int o = turned();
        int want = LayoutParams.MATCH_PARENT;
        if (keepKeyboard && keyboardHeight[o] > 0 && fullHeight[o] > keyboardHeight[o]) {
            want = fullHeight[o] - keyboardHeight[o];
        }
        FrameLayout.LayoutParams now = (FrameLayout.LayoutParams) web.getLayoutParams();
        if (now.height != want) {
            now.height = want;
            now.gravity = Gravity.TOP;
            web.setLayoutParams(now);
        }
    }

    private void setKeepKeyboard(boolean keep) {
        keepKeyboard = keep;
        web.keepKeyboard = keep;
        getPreferences(MODE_PRIVATE).edit().putBoolean("keepKeyboard", keep).apply();
        keyboard().restartInput(web);
        sizePage();
        if (keep && webShown) {
            askForKeyboard(0);
        } else if (!keep && webShown) {
            keyboard().hideSoftInputFromWindow(frame.getWindowToken(), 0);
        }
    }

    /** Main thread: the Dialogs tab says how many dialogs the page holds. */
    private void countDialogs() {
        web.evaluateJavascript("window.__oodAndroid ? __oodAndroid.dialogs() : 0",
                new android.webkit.ValueCallback<String>() {
            @Override public void onReceiveValue(String count) {
                // (the count was shown in the Dialogs tab's name until 0.1-dev23; the one display's name is its mode)
            }
        });
    }

    /** Main thread: show the Dialogs tab, or leave it for the console. */
    private void showWeb(boolean show) {
        if (webShown == show) {
            return;
        }
        if (show) {
            showTab(1);
        } else if (!nativeShown) {
            showTab(0);
        }
    }

    // ---- native views (.Android) ----

    /**
     * .Android's operations from the interpreter's thread: the whole batch is
     * done on the main thread in one go, and this thread waits for the answers.
     */
    @Override public String androidBatch(final String batch) {
        final String[] answers = new String[1];
        final CountDownLatch done = new CountDownLatch(1);
        ui.post(new Runnable() {
            @Override public void run() {
                try {
                    answers[0] = "+" + nativeViews.run(batch);
                    if (alone) {
                        curtainFor(nativeViews.count());
                    }
                } catch (RuntimeException e) {
                    answers[0] = "-" + e;
                }
                done.countDown();
            }
        });
        try {
            if (!done.await(60, TimeUnit.SECONDS)) {
                return "-no answer in 60 seconds";
            }
        } catch (InterruptedException e) {
            return "-interrupted";
        }
        return answers[0];
    }

    /** The interpreter reads the choice of renderer from the environment (js.cls). */
    private void applyRenderer() {
        try {
            android.system.Os.setenv("OOD_RENDERER", nativeDialogs ? "native" : "web", true);
            android.system.Os.setenv("OOREXX_APP", alone ? getPackageName() : "", true);      // (a program can ask whether it is an app of its own)
        } catch (Exception e) {
            append("[the renderer could not be chosen: " + e + "]\n");
        }
    }

    /** Main thread: the program's own entries, first in the app's menu. */
    @Override public void programMenu(String[] items) {
        programMenu = items;
        invalidateOptionsMenu();
    }

    /** Main thread: Android's file picker for a program; the answer goes back as the root's event "picked". */
    /** A program registered for the intents that reach the app, or took its registrations back. */
    @Override public void intentsWanted(boolean wanted) {
        intentsWanted = wanted;
        if (wanted && waitingIntent != null) {
            RexxHost.postNativeEvent("0\u001fintent\u001f" + waitingIntent);
            waitingIntent = null;
        }
    }

    /**
     * An intent has reached the app that is not "open this Rexx file": it is for a Rexx program.
     * Its record: action, data, type, then each extra as key=value, apart by 0x1C.  A stream that
     * came with it (a shared file) is copied into the cache and named by the extra org.oorexx.FILE:
     * a Rexx program cannot read a content: URI.  Java decides nothing else about it.
     */
    private void intentArrived(final Intent intent) {
        final String action = intent.getAction() == null ? "" : intent.getAction();
        final String data = intent.getDataString() == null ? "" : intent.getDataString();
        final String type = intent.getType() == null ? "" : intent.getType();
        new Thread(new Runnable() {
            @Override public void run() {
                final StringBuilder record = new StringBuilder(action).append('\u001c').append(data).append('\u001c').append(type);
                Bundle extras = null;
                try {
                    extras = intent.getExtras();
                } catch (RuntimeException e) {
                    // (extras this app cannot read)
                }
                if (extras != null) {
                    for (String key : extras.keySet()) {
                        Object value = extras.get(key);
                        record.append('\u001c').append(key).append('=').append(String.valueOf(value));
                        if (value instanceof Uri && "content".equals(((Uri) value).getScheme())) {
                            try {
                                File dir = new File(getCacheDir(), "received");
                                dir.mkdirs();
                                File target = new File(dir, safeName(displayName((Uri) value)));
                                try (InputStream in = getContentResolver().openInputStream((Uri) value);
                                     OutputStream out = new FileOutputStream(target)) {
                                    if (in == null) {
                                        throw new java.io.IOException("the stream cannot be read");
                                    }
                                    byte[] buffer = new byte[65536];
                                    int n;
                                    while ((n = in.read(buffer)) > 0) {
                                        out.write(buffer, 0, n);
                                    }
                                }
                                record.append('\u001c').append("org.oorexx.FILE=").append(target.getPath());
                            } catch (Throwable t) {
                                append("[a stream that came with an intent could not be read: " + (t.getMessage() == null ? t : t.getMessage()) + "]\n");
                            }
                        }
                    }
                }
                runOnUiThread(new Runnable() {
                    @Override public void run() {
                        if (intentsWanted) {
                            RexxHost.postNativeEvent("0\u001fintent\u001f" + record);
                        } else {
                            waitingIntent = record.toString();
                            append("[an intent arrived (" + action + (type.isEmpty() ? "" : ", " + type)
                                    + "); it waits for a program that registers for it: .Intent~register]\n");
                        }
                    }
                });
            }
        }, "intent").start();
    }

    /** A Rexx program's intent (.Intent~start): another app's activity, with or without a result. */
    @Override public String startIntent(String token, Intent intent) {
        try {
            if (token.isEmpty()) {
                startActivity(intent);
                return null;
            }
            if (intentToken != null) {
                return "an intent still waits for its result";
            }
            intentToken = token;
            startActivityForResult(intent, REQUEST_INTENT);
            return null;
        } catch (android.content.ActivityNotFoundException e) {
            intentToken = null;
            return "no app on this device takes the intent " + intent.getAction();
        } catch (RuntimeException e) {
            intentToken = null;
            return "the intent was refused: " + e;
        }
    }

    @Override public void pickFile(String token, String mime) {
        if (pickToken != null) {
            RexxHost.postNativeEvent("0\u001fpicked\u001f" + token + " ");
            return;
        }
        pickToken = token;
        Intent pick = new Intent(Intent.ACTION_OPEN_DOCUMENT);
        pick.addCategory(Intent.CATEGORY_OPENABLE);
        pick.setType(mime);
        try {
            startActivityForResult(pick, REQUEST_PICK);
        } catch (RuntimeException e) {
            pickToken = null;
            RexxHost.postNativeEvent("0\u001fpicked\u001f" + token + " ");
        }
    }

    /** The picked file is copied into the app's cache (a program reads files, not content addresses). */
    private void deliverPick(final String token, final Uri uri) {
        new Thread(new Runnable() {
            @Override public void run() {
                String path = "";
                try {
                    File dir = new File(getCacheDir(), "picked");
                    dir.mkdirs();
                    File target = new File(dir, safeName(displayName(uri)));
                    try (InputStream in = getContentResolver().openInputStream(uri);
                         OutputStream out = new FileOutputStream(target)) {
                        if (in == null) {
                            throw new java.io.IOException("the file cannot be read");
                        }
                        byte[] buffer = new byte[65536];
                        int n;
                        while ((n = in.read(buffer)) > 0) {
                            out.write(buffer, 0, n);
                        }
                    }
                    path = target.getPath();
                } catch (Throwable t) {
                    append("[the picked file could not be read: " + (t.getMessage() == null ? t : t.getMessage()) + "]\n");
                }
                RexxHost.postNativeEvent("0\u001fpicked\u001f" + token + " " + path);
            }
        }, "pick").start();
    }

    /** Main thread: a program made its first native view: its tab comes forward. */
    @Override public void nativeViewsAppeared() {
        showTab(2);
    }

    /** When the console is back at its prompt and no dialog is left, show the console. */
    private void backToConsoleIfNoDialogs() {
        ui.post(new Runnable() {
            @Override public void run() {
                if (!webShown) {
                    return;
                }
                web.evaluateJavascript("window.__oodAndroid ? __oodAndroid.dialogs() : 0",
                        new android.webkit.ValueCallback<String>() {
                    @Override public void onReceiveValue(String count) {
                        if ("0".equals(count)) {
                            showWeb(false);
                        }
                    }
                });
            }
        });
    }

    @Override public boolean dispatchKeyEvent(KeyEvent e) {
        if (nativeShown && !webShown) {
            nativeViews.keyPressed(e);
        }
        return super.dispatchKeyEvent(e);
    }

    @Override public void onBackPressed() {
        if (webShown) {
            showWeb(false);
        } else if (nativeShown && nativeViews.backPressed()) {
            // the program took it (0.1-dev27: ooDialog's native renderer closes its top dialog)
        } else if (alone) {
            moveTaskToBack(true);      // (nothing to close yet: the app goes out of sight, as an app does)
        } else {
            super.onBackPressed();
        }
    }

    // ---- programs in turn ----

    /** After a program ended: the next one waiting, or the console again. */
    private void startNext(String ended) {
        String[] next;
        synchronized (runQueue) {
            next = runQueue.poll();
        }
        if (next != null) {
            append("[starting " + new File(next[0]).getName() + "]\n");
            if (!RexxHost.start(next[0], next[1], next[2])) {
                append("[it could not be started: a program is running]\n");
            }
        } else if (!CONSOLE.equals(ended) && home != null) {
            RexxHost.start(CONSOLE);
        }
    }

    /** Programs to run one after the other, as main programs. */
    private void runInTurn(String[]... runs) {
        synchronized (runQueue) {
            for (String[] run : runs) {
                runQueue.add(run);
            }
        }
        if (!RexxHost.isPrepared() || RexxHost.isStarting(CONSOLE)) {
            return;                         // startUp, or the console's first prompt, starts what waits
        }
        if (RexxHost.isAtConsolePrompt()) {
            append("> exit\n");
            RexxHost.send("exit");          // the console ends; ended() starts what waits
        } else if (!RexxHost.isRunning()) {
            startNext(CONSOLE);
        } else {
            append("[a program is running: this starts when it has ended]\n");
        }
    }

    // ---- applications (.rxa, see RXA.md) ----

    private File appsDir() {
        return new File(new File(getFilesDir(), "rexx"), "apps");
    }

    /** The manifest's keys in upper case, as RxaManifest of rxa.cls reads them. */
    private static java.util.Map<String, String> readManifest(File file) throws java.io.IOException {
        java.util.Map<String, String> values = new java.util.HashMap<>();
        if (file.length() > 65536) {
            throw new java.io.IOException("the manifest is larger than 64 KB");
        }
        try (java.io.BufferedReader in = new java.io.BufferedReader(
                new java.io.InputStreamReader(new java.io.FileInputStream(file), "UTF-8"))) {
            String line;
            while ((line = in.readLine()) != null) {
                line = line.trim();
                int colon = line.indexOf(':');
                if (line.isEmpty() || line.startsWith("#") || colon < 1) {
                    continue;
                }
                values.put(line.substring(0, colon).trim().toUpperCase(java.util.Locale.ROOT), line.substring(colon + 1).trim());
            }
        }
        return values;
    }

    /** A relative path with no ".." part. */
    private static boolean safePath(String path) {
        String p = path.replace('\\', '/');
        if (p.isEmpty() || p.startsWith("/")) {
            return false;
        }
        for (String part : p.split("/")) {
            if (part.equals("..")) {
                return false;
            }
        }
        return true;
    }

    private static void deleteTree(File file) {
        File[] children = file.listFiles();
        if (children != null) {
            for (File child : children) {
                deleteTree(child);
            }
        }
        file.delete();
    }

    /** Unpacks an .rxa into the apps folder and starts it.  Background thread. */
    private void installRxa(Uri uri) throws java.io.IOException {
        String[] start;
        try (InputStream raw = getContentResolver().openInputStream(uri)) {
            start = unpackRxa(raw);
        }
        if (start[3].equals("yes")) {
            // once, at installation: the names its programs write the Windows way (winnames.cls)
            runInTurn(new String[] {"winnames.rex", "", start[1]}, start);
        } else {
            runInTurn(start);
        }
    }

    /** Unpacks an .rxa into the apps folder: its main program, its folder, its argument, and whether it wants Windows names. */
    private String[] unpackRxa(InputStream raw) throws java.io.IOException {
        File apps = appsDir();
        File incoming = new File(apps, ".incoming");
        deleteTree(incoming);
        if (!incoming.mkdirs()) {
            throw new java.io.IOException("cannot make " + incoming);
        }
        String root = incoming.getCanonicalPath() + File.separator;
        int count = 0;
        long total = 0;
        try (java.util.zip.ZipInputStream zip = new java.util.zip.ZipInputStream(raw)) {
            java.util.zip.ZipEntry entry;
            byte[] buffer = new byte[65536];
            while ((entry = zip.getNextEntry()) != null) {
                String name = entry.getName().replace('\\', '/');
                if (!safePath(name.endsWith("/") ? name + "x" : name)) {
                    throw new java.io.IOException("the entry \"" + entry.getName() + "\" is absolute or has a \"..\" part");
                }
                File target = new File(incoming, name);
                if (!target.getCanonicalPath().startsWith(root)) {
                    throw new java.io.IOException("the entry \"" + entry.getName() + "\" leaves the application's folder");
                }
                if (entry.isDirectory()) {
                    target.mkdirs();
                    continue;
                }
                if (++count > 5000) {
                    throw new java.io.IOException("more than 5000 files");
                }
                target.getParentFile().mkdirs();
                try (OutputStream out = new FileOutputStream(target)) {
                    int n;
                    while ((n = zip.read(buffer)) > 0) {
                        total += n;
                        if (total > 200L * 1024 * 1024) {
                            throw new java.io.IOException("more than 200 MB unpacked");
                        }
                        out.write(buffer, 0, n);
                    }
                }
            }
        }
        File manifestFile = new File(incoming, "RXA-INF/MANIFEST");
        if (!manifestFile.isFile()) {
            throw new java.io.IOException("RXA-INF/MANIFEST is missing: not an .rxa application");
        }
        java.util.Map<String, String> manifest = readManifest(manifestFile);
        String name = manifest.get("NAME");
        String main = manifest.get("MAIN");
        if (!"1".equals(manifest.get("RXA-VERSION"))) {
            throw new java.io.IOException("Rxa-Version is not 1");
        }
        if (name == null || !name.matches("[A-Za-z0-9_-][A-Za-z0-9._-]*")) {
            throw new java.io.IOException("Name is missing or has a character that is not a letter, a digit, '.', '_' or '-'");
        }
        if (main == null || !safePath(main) || !new File(incoming, main).isFile()) {
            throw new java.io.IOException("Main is missing, not inside the application, or not in the archive");
        }
        String needs = manifest.get("NEEDS");
        if (needs != null) {
            for (String need : needs.trim().split("\\s+")) {
                if (!need.isEmpty() && !need.equalsIgnoreCase("ooDialog")) {
                    throw new java.io.IOException("it needs \"" + need + "\", which this app does not have");
                }
            }
        }
        File target = new File(apps, name);
        deleteTree(target);
        if (!incoming.renameTo(target)) {
            throw new java.io.IOException("cannot put it at " + target);
        }
        String version = manifest.get("VERSION");
        append("[installed " + name + (version == null ? "" : " " + version) + ": " + count + " files, " + total + " bytes]\n");
        return new String[] {new File(target, main).getPath(), target.getPath(),
                manifest.get("ARGUMENTS") == null ? "" : manifest.get("ARGUMENTS"),
                "yes".equalsIgnoreCase(manifest.get("WINDOWS-NAMES")) ? "yes" : "no"};
    }

    /** The installed applications; the one picked is started. */
    private void chooseApp() {
        File[] dirs = appsDir().listFiles();
        java.util.ArrayList<String> found = new java.util.ArrayList<>();
        if (dirs != null) {
            for (File dir : dirs) {
                if (dir.isDirectory() && !dir.getName().startsWith(".") && new File(dir, "RXA-INF/MANIFEST").isFile()) {
                    found.add(dir.getName());
                }
            }
        }
        if (found.isEmpty()) {
            append("[no applications yet: open an .rxa file with Open]\n");
            return;
        }
        java.util.Collections.sort(found);
        final String[] names = found.toArray(new String[0]);
        new AlertDialog.Builder(this).setTitle("Run an application").setItems(names, new DialogInterface.OnClickListener() {
            @Override public void onClick(DialogInterface dialog, int which) {
                try {
                    File dir = new File(appsDir(), names[which]);
                    java.util.Map<String, String> manifest = readManifest(new File(dir, "RXA-INF/MANIFEST"));
                    String main = manifest.get("MAIN");
                    if (main == null || !safePath(main) || !new File(dir, main).isFile()) {
                        append("[" + names[which] + ": its Main is not there]\n");
                        return;
                    }
                    runInTurn(new String[] {new File(dir, main).getPath(), dir.getPath(),
                            manifest.get("ARGUMENTS") == null ? "" : manifest.get("ARGUMENTS")});
                } catch (java.io.IOException e) {
                    append("[" + names[which] + ": " + e.getMessage() + "]\n");
                }
            }
        }).show();
    }

    // ---- scripts ----

    private File scriptsDir() {
        return new File(new File(getFilesDir(), "rexx"), "scripts");
    }

    /** A script opened from another app (a file manager's "open with"). */
    private void openFromIntent(Intent intent) {
        if (alone && (intent == null || !Intent.ACTION_SEND.equals(intent.getAction()))) {
            return;                    // (an app of its own opens no scripts)
        }
        if (intent != null && Intent.ACTION_VIEW.equals(intent.getAction()) && intent.getData() != null) {
            Uri uri = intent.getData();
            intent.setData(null);       // not again when the screen is made again
            importAndRun(uri);
        } else if (intent != null && intent.getAction() != null && !Intent.ACTION_MAIN.equals(intent.getAction())
                && !Intent.ACTION_VIEW.equals(intent.getAction())) {
            Intent arrived = new Intent(intent);
            intent.setAction(Intent.ACTION_MAIN);     // not again when the screen is made again
            intentArrived(arrived);
        }
    }

    @Override public void askPermissions(String token, String[] names) {
        if (accessToken != null || names.length == 0) {
            RexxHost.postNativeEvent("0\u001fpermission\u001f" + token + " ");
            return;
        }
        accessToken = token;
        requestPermissions(names, REQUEST_ACCESS);
    }

    @Override public void onRequestPermissionsResult(int request, String[] names, int[] results) {
        if (request != REQUEST_ACCESS || accessToken == null) {
            return;
        }
        StringBuilder answer = new StringBuilder(accessToken);
        for (int one : results) {
            answer.append(one == android.content.pm.PackageManager.PERMISSION_GRANTED ? " 1" : " 0");
        }
        accessToken = null;
        RexxHost.postNativeEvent("0\u001fpermission\u001f" + answer);
    }

    @Override protected void onActivityResult(int request, int result, Intent data) {
        super.onActivityResult(request, result, data);
        if (request == REQUEST_OPEN && result == RESULT_OK && data != null && data.getData() != null) {
            importAndRun(data.getData());
        }
        if (request == REQUEST_INTENT && intentToken != null) {
            // token, the result code (-1 is RESULT_OK), then lines: the data, each extra as key=value
            StringBuilder answer = new StringBuilder(intentToken).append(' ').append(result).append('\n');
            intentToken = null;
            if (data != null) {
                answer.append(data.getDataString() == null ? "" : data.getDataString());
                Bundle extras = null;
                try {
                    extras = data.getExtras();
                } catch (RuntimeException e) {
                    // (another app's extras this app cannot read)
                }
                if (extras != null) {
                    for (String key : extras.keySet()) {
                        answer.append('\n').append(key).append('=')
                              .append(String.valueOf(extras.get(key)).replace('\n', ' '));
                    }
                }
            }
            RexxHost.postNativeEvent("0\u001factivity\u001f" + answer);
        }
        if (request == REQUEST_PICK && pickToken != null) {
            String token = pickToken;
            pickToken = null;
            if (result == RESULT_OK && data != null && data.getData() != null) {
                deliverPick(token, data.getData());
            } else {
                RexxHost.postNativeEvent("0\u001fpicked\u001f" + token + " ");
            }
        }
    }

    /** Copies the chosen file into the app's scripts folder, then runs it. */
    private void importAndRun(final Uri uri) {
        new Thread(new Runnable() {
            @Override public void run() {
                try {
                    String shown = displayName(uri);
                    if (shown.toLowerCase(java.util.Locale.ROOT).endsWith(".rxa")) {
                        append("[opening the application " + shown + "]\n");
                        installRxa(uri);
                        return;
                    }
                    String name = safeName(shown);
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
                    append("[could not open it: " + (t.getMessage() == null ? t : t.getMessage()) + "]\n");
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
        } else if (RexxHost.isStarting(CONSOLE)) {
            pendingCall = call;             // its first prompt takes it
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

    /** The programs that came with the app (samples in the files folder). */
    private void chooseSample() {
        final String[] names = {"phonetest.rex", "nativehello.rex", "nativekit.rex", "nativeapp.rex", "nativepaint.rex", "androidcheck.rex", "oodhello.rex", "controls.rex", "views.rex", "menu.rex", "sketch.rex", "intents.rex", "access.rex", "oodcheck.rex"};
        new AlertDialog.Builder(this).setTitle("Run a sample").setItems(names, new DialogInterface.OnClickListener() {
            @Override public void onClick(DialogInterface dialog, int which) { runConsoleLine("call '" + names[which] + "'"); }
        }).show();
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
        if (alone) {
            keep(text);
            return;
        }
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
                    // To the end, without touching the focus.  fullScroll(FOCUS_DOWN) also moves
                    // the focus into the console, even while another tab is shown: each SAY of a
                    // program took the focus from the native edit being typed into (Tom Dyer's
                    // diagnosis, 31 Dec 2026: "a say on change ... pulling it").
                    @Override public void run() {
                        View last = scroll.getChildAt(0);
                        if (last != null) {
                            scroll.scrollTo(0, Math.max(0, last.getBottom() - scroll.getHeight() + scroll.getPaddingBottom()));
                        }
                    }
                });
            }
        });
    }

    @Override public boolean onCreateOptionsMenu(Menu menu) {
        if (alone) {
            return false;
        }
        menu.add(0, MENU_HALT, 0, "Halt").setShowAsAction(MenuItem.SHOW_AS_ACTION_IF_ROOM);
        for (int i = 0; i < programMenu.length; i++) {
            menu.add(1, MENU_PROGRAM + i, 0, programMenu[i]);
        }
        menu.add(0, MENU_OPEN, 1, "Open script or app\u2026");
        menu.add(0, MENU_APPS, 2, "Apps\u2026");
        menu.add(0, MENU_SCRIPTS, 2, "Scripts\u2026");
        menu.add(0, MENU_SAMPLES, 3, "Samples\u2026");
        menu.add(0, MENU_SELFTEST, 3, "Self-test");

        menu.add(0, MENU_NATIVE, 4, "Mode: native views (off: WASM)").setCheckable(true).setChecked(nativeDialogs);
        menu.add(0, MENU_KEYBOARD, 4, "Keep keyboard on Dialogs").setCheckable(true).setChecked(keepKeyboard);
        menu.add(0, MENU_CLEAR, 4, "Clear");
        menu.add(0, MENU_RESTART, 5, "Restart");
        return true;
    }

    @Override public boolean onOptionsItemSelected(MenuItem item) {
        if (item.getItemId() >= MENU_PROGRAM && item.getItemId() < MENU_PROGRAM + programMenu.length) {
            RexxHost.postNativeEvent("0\u001fmenu\u001f" + (item.getItemId() - MENU_PROGRAM + 1) + " " + item.getTitle());
            return true;
        }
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
            case MENU_APPS:
                chooseApp();
                return true;
            case MENU_SAMPLES:
                chooseSample();
                return true;

            case MENU_SELFTEST:
                runConsoleLine("call 'selftest.rex'; call 'oodcheck.rex'; call 'androidcheck.rex'");
                return true;
            case MENU_NATIVE:
                // ooDialog's renderer is chosen when an interpreter makes its first dialog, so
                // the console is started again to take the change
                nativeDialogs = !nativeDialogs;
                item.setChecked(nativeDialogs);
                getPreferences(MODE_PRIVATE).edit().putBoolean("nativeDialogs", nativeDialogs).apply();
                applyRenderer();
                displayNative = nativeDialogs;
                paintTabs();
                append("[mode: dialogs now use " + (nativeDialogs ? "native views" : "the web view (WASM)") + "; the console starts again]\n");
                if (RexxHost.isAtConsolePrompt()) {
                    runInTurn(new String[] {CONSOLE, "", ""});
                } else {
                    append("[a program is running: the change is taken when the console next starts (Halt, then Restart)]\n");
                }
                return true;
            case MENU_KEYBOARD:
                setKeepKeyboard(!keepKeyboard);
                item.setChecked(keepKeyboard);
                return true;
            case MENU_CLEAR:
                output.setText("");
                return true;
            case MENU_RESTART:
                if (RexxHost.isAtConsolePrompt()) {
                    append("[the console is already running]\n");
                } else if (RexxHost.isRunning()) {
                    append("[a program is running: Halt it first]\n");
                } else if (home != null && RexxHost.start(CONSOLE)) {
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
