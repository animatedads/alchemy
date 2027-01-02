/*----------------------------------------------------------------------------*/
/* Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.                */
/* This program and the accompanying materials are made available under the   */
/* terms of the Common Public License v1.0 which accompanies this             */
/* distribution.                                                              */
/*                                                                            */
/* Architecture: Tom Dyer.  Coding: Claude (Fable 5.2).                       */
/*----------------------------------------------------------------------------*/
#include "orxhost.hpp"
#include "oorexxapi.h"
#include <unistd.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <mutex>
#include <stdio.h>

namespace
{
    std::mutex     hostLock;                 // guards current
    RexxInstance  *current = NULL;           // the instance orxhost_run is in
    const OrxHostIO *currentIO = NULL;       // its I/O (one run at a time)
    std::string homeDirectory;               // the interpreter's home (orxhost_prepare)

    // Is the monitor NAME of this interpreter (.output, .error, .input,
    // .traceOutput) still sending to its standard destination?  A program
    // may point it elsewhere (ooRexxTry collects its SAY lines that way); an
    // exit that took the line would take it away from the program, so the
    // exit steps aside and ooRexx sends the line where the program said.
    bool standard(RexxExitContext *context, const char *name, const char *destination)
    {
        RexxDirectoryObject local = context->GetLocalEnvironment();
        if (local == NULLOBJECT) return true;
        RexxObjectPtr monitor = context->DirectoryAt(local, name);
        RexxObjectPtr usual = context->DirectoryAt(local, destination);
        if (monitor == NULLOBJECT || usual == NULLOBJECT) return true;
        RexxObjectPtr current = context->SendMessage0(monitor, "CURRENT");
        if (context->CheckCondition() || current == NULLOBJECT)
        {
            context->ClearCondition();
            return true;
        }
        // (an object reference of this API is the object's address)
        return current == usual;
    }

    // Session I/O exit: SAY, trace and error text out, PULL and debug in.
    // ooRexx calls this on whichever of its threads does the I/O.
    int REXXENTRY sessionIO(RexxExitContext *context, int function, int subfunction, PEXIT parms)
    {
        const OrxHostIO *io = currentIO;
        if (io == NULL)
        {
            return RXEXIT_NOT_HANDLED;
        }
        switch (subfunction)
        {
            case RXSIOSAY:
            {
                if (!standard(context, "OUTPUT", "STDOUT")) return RXEXIT_NOT_HANDLED;
                RXSIOSAY_PARM *p = (RXSIOSAY_PARM *)parms;
                io->output(io->user, p->rxsio_string.strptr, p->rxsio_string.strlength, false);
                return RXEXIT_HANDLED;
            }
            case RXSIOTRC:
            {
                if (!standard(context, "TRACEOUTPUT", "ERROR") || !standard(context, "ERROR", "STDERR")) return RXEXIT_NOT_HANDLED;
                RXSIOTRC_PARM *p = (RXSIOTRC_PARM *)parms;
                io->output(io->user, p->rxsio_string.strptr, p->rxsio_string.strlength, true);
                return RXEXIT_HANDLED;
            }
            case RXSIOTRD:
            case RXSIODTR:
            {
                if (!standard(context, "INPUT", "STDIN")) return RXEXIT_NOT_HANDLED;
                // both parameter blocks are one RXSTRING
                RXSIOTRD_PARM *p = (RXSIOTRD_PARM *)parms;
                std::string line;
                if (!io->input(io->user, line))
                {
                    line.clear();
                }
                if (line.length() >= p->rxsiotrd_retc.strlength)
                {
                    // ooRexx frees a buffer we replace with RexxFreeMemory
                    p->rxsiotrd_retc.strptr = (char *)RexxAllocateMemory(line.length() + 1);
                }
                memcpy(p->rxsiotrd_retc.strptr, line.c_str(), line.length() + 1);
                p->rxsiotrd_retc.strlength = line.length();
                return RXEXIT_HANDLED;
            }
        }
        return RXEXIT_NOT_HANDLED;
    }
}


namespace
{
    // ADDRESS ANDROID: the command goes to the host as it is; what the host
    // does with it is the host's (the app's Java side, or a test).
    RexxObjectPtr REXXENTRY androidCommand(RexxExitContext *context, RexxStringObject address, RexxStringObject command)
    {
        const OrxHostIO *io = currentIO;
        if (io == NULL || io->command == NULL)
        {
            context->RaiseCondition("FAILURE", command, NULLOBJECT, context->WholeNumberToObject(-1));
            return NULLOBJECT;
        }
        std::string reply;
        int rc = io->command(io->user, context->StringData(command), context->StringLength(command), reply);
        context->SetContextVariable("ANDROID.REPLY", context->NewString(reply.c_str(), reply.length()));
        if (rc < 0)
        {
            // an unknown command or one the host could not do: FAILURE, as
            // the system command environment raises it
            context->RaiseCondition("FAILURE", command, NULLOBJECT, context->WholeNumberToObject(rc));
            return NULLOBJECT;
        }
        return context->WholeNumberToObject(rc);
    }
}


// ---- the routines of the in-process package "orxhost" (js.cls calls them) ---

// AndroidWebEval(script): run JavaScript in the app's web view, answer its
// value as a string.
RexxRoutine1(RexxStringObject, AndroidWebEval, RexxStringObject, script)
{
    const OrxHostIO *io = currentIO;
    std::string result;
    if (io == NULL || io->webEval == NULL)
    {
        context->RaiseException1(Rexx_Error_Execution_user_defined, context->String("this host has no web view"));
        return NULLOBJECT;
    }
    if (!io->webEval(io->user, context->StringData(script), context->StringLength(script), result))
    {
        context->RaiseException1(Rexx_Error_Execution_user_defined, context->String(("web view: " + result).c_str()));
        return NULLOBJECT;
    }
    return context->NewString(result.c_str(), result.length());
}

// AndroidWebNext(ms): wait up to ms milliseconds for an event record of the
// page; "" when none came.
RexxRoutine1(RexxStringObject, AndroidWebNext, int, ms)
{
    const OrxHostIO *io = currentIO;
    std::string record;
    if (io == NULL || io->webNext == NULL || !io->webNext(io->user, ms, record))
    {
        return context->NullString();
    }
    return context->NewString(record.c_str(), record.length());
}

// AndroidBatch(operations): the device's and the views' operations, many in
// one call; answers one string a record, 1E between.
RexxRoutine1(RexxStringObject, AndroidBatch, RexxStringObject, batch)
{
    const OrxHostIO *io = currentIO;
    std::string answers;
    if (io == NULL || io->androidBatch == NULL)
    {
        context->RaiseException1(Rexx_Error_Execution_user_defined, context->String("this host has no Android device behind it"));
        return NULLOBJECT;
    }
    if (!io->androidBatch(io->user, context->StringData(batch), context->StringLength(batch), answers))
    {
        context->RaiseException1(Rexx_Error_Execution_user_defined, context->String(("Android: " + answers).c_str()));
        return NULLOBJECT;
    }
    return context->NewString(answers.c_str(), answers.length());
}

// AndroidEvent(ms): wait up to ms milliseconds for an event record of a
// native view; "" when none came.
RexxRoutine1(RexxStringObject, AndroidEvent, int, ms)
{
    const OrxHostIO *io = currentIO;
    std::string record;
    if (io == NULL || io->androidNext == NULL || !io->androidNext(io->user, ms, record))
    {
        return context->NullString();
    }
    return context->NewString(record.c_str(), record.length());
}

// AndroidJsString(text): text as a JavaScript string literal, quotes
// included.  Rexx strings are bytes: well-formed UTF-8 goes through as it
// is, a byte that is not part of it goes as the character of that number
// (Latin-1), and control characters, quotes and the backslash are escaped.
RexxRoutine1(RexxStringObject, AndroidJsString, RexxStringObject, text)
{
    const unsigned char *in = (const unsigned char *)context->StringData(text);
    size_t length = context->StringLength(text);
    std::string out;
    out.reserve(length + 2);
    out += '"';
    char hex[8];
    for (size_t i = 0; i < length; )
    {
        unsigned char c = in[i];
        if (c == '"' || c == '\\')
        {
            out += '\\';
            out += (char)c;
            i++;
        }
        else if (c < 0x20 || c == 0x7f)
        {
            snprintf(hex, sizeof(hex), "\\u%04x", c);
            out += hex;
            i++;
        }
        else if (c < 0x80)
        {
            out += (char)c;
            i++;
        }
        else
        {
            // a UTF-8 sequence of 2 to 4 bytes, or a stray byte
            size_t extra = (c >= 0xc2 && c <= 0xdf) ? 1 : (c >= 0xe0 && c <= 0xef) ? 2 : (c >= 0xf0 && c <= 0xf4) ? 3 : 0;
            bool whole = extra > 0 && i + extra < length;
            for (size_t k = 1; whole && k <= extra; k++)
            {
                whole = (in[i + k] & 0xc0) == 0x80;
            }
            // U+2028 and U+2029 end a line in old JavaScript sources
            if (whole && extra == 2 && c == 0xe2 && in[i + 1] == 0x80 && (in[i + 2] == 0xa8 || in[i + 2] == 0xa9))
            {
                out += in[i + 2] == 0xa8 ? "\\u2028" : "\\u2029";
                i += 3;
            }
            else if (whole)
            {
                out.append((const char *)in + i, extra + 1);
                i += extra + 1;
            }
            else
            {
                snprintf(hex, sizeof(hex), "\\u%04x", c);
                out += hex;
                i++;
            }
        }
    }
    out += '"';
    return context->NewString(out.c_str(), out.length());
}

namespace
{
    RexxRoutineEntry orxhostRoutines[] =
    {
        REXX_TYPED_ROUTINE(AndroidWebEval, AndroidWebEval),
        REXX_TYPED_ROUTINE(AndroidWebNext, AndroidWebNext),
        REXX_TYPED_ROUTINE(AndroidJsString, AndroidJsString),
        REXX_TYPED_ROUTINE(AndroidBatch, AndroidBatch),
        REXX_TYPED_ROUTINE(AndroidEvent, AndroidEvent),
        REXX_LAST_ROUTINE()
    };

    RexxPackageEntry orxhostPackage =
    {
        STANDARD_PACKAGE_HEADER
        REXX_INTERPRETER_4_0_0,
        "orxhost",
        "0.2",
        NULL,
        NULL,
        orxhostRoutines,
        NULL
    };
}


std::string orxhost_prepare(const char *filesDir)
{
    if (chdir(filesDir) != 0)
    {
        return std::string("cannot enter ") + filesDir;
    }
    std::string dir(filesDir);
    homeDirectory = dir;
    struct stat info;
    if (stat((dir + "/rexx.img").c_str(), &info) != 0)
    {
        return "rexx.img is not in " + dir;
    }
    // an app has no home, no /tmp and no install prefix: all three are here
    setenv("HOME", filesDir, 1);
    setenv("TMPDIR", (dir + "/tmp").c_str(), 1);
    mkdir((dir + "/tmp").c_str(), 0700);
    // scripts the user opens are copied to scripts/: they find each other
    mkdir((dir + "/scripts").c_str(), 0700);
    setenv("REXX_PATH", (dir + ":" + dir + "/scripts:" + dir + "/crypto").c_str(), 1);
    // the image is taken from beside librexx, then the current directory,
    // then PATH: librexx is inside the APK, so the current directory it is
    const char *path = getenv("PATH");
    setenv("PATH", (dir + ":" + (path == NULL ? "/system/bin" : path)).c_str(), 1);
    return "";
}


int orxhost_run(const char *program, const char *directory, const char *argument, const OrxHostIO &io, std::string &result)
{
    RexxContextExit exits[2];
    exits[0].handler = sessionIO;
    exits[0].sysexit_code = RXSIO;
    exits[1].handler = NULL;
    exits[1].sysexit_code = RXENDLST;

    RexxContextEnvironment environments[2];
    environments[0].handler = androidCommand;
    environments[0].name = "ANDROID";
    environments[1].handler = NULL;
    environments[1].name = "";

    // "LIBRARY orxhost" in a Rexx file means the routines above, in this
    // process: nothing is loaded by name
    RexxLibraryPackage package;
    package.registeredName = "orxhost";
    package.table = &orxhostPackage;

    RexxOption options[4];
    options[0].optionName = DIRECT_EXITS;
    options[0].option = (void *)exits;
    options[1].optionName = DIRECT_ENVIRONMENTS;
    options[1].option = (void *)environments;
    options[2].optionName = REGISTER_LIBRARY;
    options[2].option = (void *)&package;
    options[3].optionName = NULL;

    RexxInstance *instance;
    RexxThreadContext *context;
    {
        std::lock_guard<std::mutex> guard(hostLock);
        currentIO = &io;
    }
    if (!RexxCreateInterpreter(&instance, &context, options))
    {
        std::lock_guard<std::mutex> guard(hostLock);
        currentIO = NULL;
        return -1;
    }
    {
        std::lock_guard<std::mutex> guard(hostLock);
        current = instance;
    }

    // The interpreter was made with its home current (the image is found
    // there).  The program itself may want its own folder current, as a
    // program started from its folder on a desktop has.
    bool moved = directory != NULL && directory[0] != '\0' && chdir(directory) == 0;

    int rc = 0;
    RexxArrayObject args;
    if (argument != NULL && argument[0] != '\0')
    {
        args = context->NewArray(1);
        context->ArrayPut(args, context->String(argument), 1);
    }
    else
    {
        args = context->NewArray(0);
    }
    RexxObjectPtr value = context->CallProgram(program, args);
    if (context->CheckCondition())
    {
        RexxCondition condition;
        RexxDirectoryObject info = context->GetConditionInfo();
        context->DecodeConditionInfo(info, &condition);
        rc = condition.code != 0 ? (int)condition.rc : 1;
        // the standard error text, through the exit above
        context->DisplayCondition();
        context->ClearCondition();
    }
    else if (value != NULLOBJECT)
    {
        result = context->ObjectToStringValue(value);
    }
    {
        std::lock_guard<std::mutex> guard(hostLock);
        current = NULL;
    }
    instance->Terminate();
    if (moved && !homeDirectory.empty())
    {
        if (chdir(homeDirectory.c_str()) != 0)
        {
            rc = rc == 0 ? -2 : rc;      // the home is gone: the next run would not find its files
        }
    }
    {
        std::lock_guard<std::mutex> guard(hostLock);
        currentIO = NULL;
    }
    return rc;
}


void orxhost_halt()
{
    std::lock_guard<std::mutex> guard(hostLock);
    if (current != NULL)
    {
        current->Halt();
    }
}
