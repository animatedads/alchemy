/*----------------------------------------------------------------------------*/
/* Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.                */
/* This program and the accompanying materials are made available under the   */
/* terms of the Common Public License v1.0 which accompanies this             */
/* distribution.                                                              */
/*                                                                            */
/* Architecture: Tom Dyer.  Coding: Claude (Fable 5.2).                       */
/*----------------------------------------------------------------------------*/
// The ooRexx host of an Android app, without any Java in it: the JNI layer
// (orxhost_jni.cpp) and the test program (hosttest.cpp) both sit on this.
#ifndef orxhost_Included
#define orxhost_Included

#include <string>

struct OrxHostIO
{
    // a line of SAY or trace output (no line end)
    void (*output)(void *user, const char *text, size_t length, bool trace);
    // a line for PULL / LINEIN(); false at end of input
    bool (*input)(void *user, std::string &line);
    // a command given to ADDRESS ANDROID; returns its return code (RC) and
    // may fill reply, which the program finds in the variable ANDROID.REPLY
    int (*command)(void *user, const char *text, size_t length, std::string &reply);
    // The web view (ooDialog's page lives in it).  webEval runs JavaScript
    // there and gives its value as text; false: there is no web view, and
    // result says why.  webNext waits up to ms for one event record from the
    // page; false: none came.  Either may be NULL (a host with no web view).
    bool (*webEval)(void *user, const char *script, size_t length, std::string &result);
    bool (*webNext)(void *user, int ms, std::string &record);
    // The device and its native views (.Android, android.cls).  androidBatch
    // takes a list of operations (records apart by 1E, fields by 1F), does
    // them in one go and gives one answer a record, 1E between; false: this
    // host has none, and answers says why.  androidNext waits up to ms for one
    // event record of a view; false: none came.  Either may be NULL.
    bool (*androidBatch)(void *user, const char *batch, size_t length, std::string &answers);
    bool (*androidNext)(void *user, int ms, std::string &record);
    void *user;
};

// Make filesDir the interpreter's home: the image (rexx.img) and the class
// files are looked for there.  Returns "" or what is missing.
std::string orxhost_prepare(const char *filesDir);

// Run a program on this thread to its end.  directory: "" or the directory
// that is current while it runs (an app's own folder; the interpreter's home
// is current again afterwards).  argument: "" or the program's one argument
// string.  Returns 0, or the Rexx error code (its message has gone to
// io.output), or -1 if no interpreter could be made.  result gets what the
// program returned.
int orxhost_run(const char *program, const char *directory, const char *argument, const OrxHostIO &io, std::string &result);

// Ask the program running in orxhost_run (on another thread) to halt.
void orxhost_halt();

#endif
