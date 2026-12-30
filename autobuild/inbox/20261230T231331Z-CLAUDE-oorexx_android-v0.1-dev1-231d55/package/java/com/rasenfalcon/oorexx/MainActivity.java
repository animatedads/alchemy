/*
 * Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.
 * Made available under the Common Public License v1.0.
 * Architecture: Tom Dyer.  Coding: Claude (Fable 5.2).
 */
package com.rasenfalcon.oorexx;

import android.app.Activity;
import android.graphics.Typeface;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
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

/**
 * The console: an ordinary Android screen (action bar, scrolling text, an
 * input line and a Send button) with an ooRexx program behind it.  Every
 * step of start-up is written on the screen, so a failure names its step.
 */
public final class MainActivity extends Activity implements RexxHost.Listener {
    private static final int MAX_CHARS = 200000;
    private static final int MENU_HALT = 1, MENU_CLEAR = 2, MENU_RESTART = 3;

    private final Handler ui = new Handler(Looper.getMainLooper());
    private final StringBuilder pending = new StringBuilder();
    private boolean flushPosted;
    private TextView output;
    private ScrollView scroll;
    private EditText input;
    private String home;

    @Override protected void onCreate(Bundle state) {
        super.onCreate(state);
        setTitle("ooRexx");

        int pad = (int) (8 * getResources().getDisplayMetrics().density);
        LinearLayout root = new LinearLayout(this);
        root.setOrientation(LinearLayout.VERTICAL);
        root.setFitsSystemWindows(true);

        output = new TextView(this);
        output.setTypeface(Typeface.MONOSPACE);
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
        input.setHint("Rexx instruction");
        input.setSingleLine(true);
        input.setTypeface(Typeface.MONOSPACE);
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
        append("> " + line + "\n");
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
        menu.add(0, MENU_CLEAR, 1, "Clear");
        menu.add(0, MENU_RESTART, 2, "Restart");
        return true;
    }

    @Override public boolean onOptionsItemSelected(MenuItem item) {
        switch (item.getItemId()) {
            case MENU_HALT:
                RexxHost.halt();
                return true;
            case MENU_CLEAR:
                output.setText("");
                return true;
            case MENU_RESTART:
                if (RexxHost.isRunning()) {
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
