/*
 * Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.
 * Made available under the Common Public License v1.0.
 * Architecture: Tom Dyer.  Coding: Claude (Fable 5.2).
 */
package com.rasenfalcon.oorexx;

import android.content.Context;
import android.text.InputType;
import android.view.inputmethod.BaseInputConnection;
import android.view.inputmethod.EditorInfo;
import android.view.inputmethod.InputConnection;
import android.webkit.WebView;

/**
 * The web view of the Dialogs tab.  It can keep the soft keyboard: a plain
 * web view gives the keyboard a connection only while a text field of the
 * page has the focus, so the keyboard goes and comes as the focus moves and
 * the dialog jumps (Tom Dyer, 31 Dec 2026).  With keepKeyboard this view is
 * always something to type into; with no field focused the keys arrive as
 * key events.  The keyboard is also told not to take the whole screen in
 * landscape.
 */
final class OodWebView extends WebView {
    volatile boolean keepKeyboard;

    OodWebView(Context context) {
        super(context);
    }

    @Override public boolean onCheckIsTextEditor() {
        return keepKeyboard || super.onCheckIsTextEditor();
    }

    @Override public InputConnection onCreateInputConnection(EditorInfo attrs) {
        InputConnection connection = super.onCreateInputConnection(attrs);
        attrs.imeOptions |= EditorInfo.IME_FLAG_NO_EXTRACT_UI | EditorInfo.IME_FLAG_NO_FULLSCREEN;
        if (connection == null && keepKeyboard) {
            attrs.inputType = InputType.TYPE_NULL;
            return new BaseInputConnection(this, false);
        }
        return connection;
    }
}
