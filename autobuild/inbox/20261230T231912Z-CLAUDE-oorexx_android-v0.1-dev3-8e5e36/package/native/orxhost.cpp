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

namespace
{
    std::mutex     hostLock;                 // guards current
    RexxInstance  *current = NULL;           // the instance orxhost_run is in
    const OrxHostIO *currentIO = NULL;       // its I/O (one run at a time)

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
                RXSIOSAY_PARM *p = (RXSIOSAY_PARM *)parms;
                io->output(io->user, p->rxsio_string.strptr, p->rxsio_string.strlength, false);
                return RXEXIT_HANDLED;
            }
            case RXSIOTRC:
            {
                RXSIOTRC_PARM *p = (RXSIOTRC_PARM *)parms;
                io->output(io->user, p->rxsio_string.strptr, p->rxsio_string.strlength, true);
                return RXEXIT_HANDLED;
            }
            case RXSIOTRD:
            case RXSIODTR:
            {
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


std::string orxhost_prepare(const char *filesDir)
{
    if (chdir(filesDir) != 0)
    {
        return std::string("cannot enter ") + filesDir;
    }
    std::string dir(filesDir);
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
    setenv("REXX_PATH", (dir + ":" + dir + "/scripts").c_str(), 1);
    // the image is taken from beside librexx, then the current directory,
    // then PATH: librexx is inside the APK, so the current directory it is
    const char *path = getenv("PATH");
    setenv("PATH", (dir + ":" + (path == NULL ? "/system/bin" : path)).c_str(), 1);
    return "";
}


int orxhost_run(const char *program, const OrxHostIO &io, std::string &result)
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

    RexxOption options[3];
    options[0].optionName = DIRECT_EXITS;
    options[0].option = (void *)exits;
    options[1].optionName = DIRECT_ENVIRONMENTS;
    options[1].option = (void *)environments;
    options[2].optionName = NULL;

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

    int rc = 0;
    RexxArrayObject args = context->NewArray(0);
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
