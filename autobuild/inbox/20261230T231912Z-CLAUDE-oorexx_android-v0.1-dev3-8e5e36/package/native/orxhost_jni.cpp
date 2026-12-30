/*----------------------------------------------------------------------------*/
/* Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.                */
/* This program and the accompanying materials are made available under the   */
/* terms of the Common Public License v1.0 which accompanies this             */
/* distribution.                                                              */
/*                                                                            */
/* Architecture: Tom Dyer.  Coding: Claude (Fable 5.2).                       */
/*----------------------------------------------------------------------------*/
// The Java face of orxhost.  The natives are registered by hand in
// JNI_OnLoad, so a Java method and its C++ function cannot drift apart by
// name: a mismatch stops the library from loading, with the reason in logcat.
#include <jni.h>
#include <pthread.h>
#include <stdlib.h>
#include <android/log.h>
#include "orxhost.hpp"

#define HOST_CLASS "com/rasenfalcon/oorexx/RexxHost"
#define LOG(...) __android_log_print(ANDROID_LOG_INFO, "ooRexx", __VA_ARGS__)

namespace
{
    JavaVM   *vm = NULL;
    jclass    hostClass = NULL;       // global reference
    jmethodID onOutput = NULL;        // static void onOutput(byte[] text, boolean trace)
    jmethodID onInput = NULL;         // static byte[] onInput()
    jmethodID onCommand = NULL;       // static byte[] onCommand(byte[] command): "rc\nreply"
    pthread_key_t attachedKey;

    void detach(void *)
    {
        vm->DetachCurrentThread();
    }

    // ooRexx makes threads of its own (REPLY, START, guarded methods): one
    // that reaches the exit is attached to the Java VM here, and detached
    // when it ends.
    JNIEnv *env()
    {
        JNIEnv *e = NULL;
        if (vm->GetEnv((void **)&e, JNI_VERSION_1_6) == JNI_OK)
        {
            return e;
        }
        if (vm->AttachCurrentThread(&e, NULL) != JNI_OK)
        {
            return NULL;
        }
        pthread_setspecific(attachedKey, (void *)1);
        return e;
    }

    // Text crosses as bytes: Rexx strings are bytes and need not be UTF-8,
    // which NewStringUTF would abort on.  Java decides how to show them.
    void output(void *, const char *text, size_t length, bool trace)
    {
        JNIEnv *e = env();
        if (e == NULL) return;
        jbyteArray bytes = e->NewByteArray((jsize)length);
        if (bytes == NULL) { e->ExceptionClear(); return; }
        e->SetByteArrayRegion(bytes, 0, (jsize)length, (const jbyte *)text);
        e->CallStaticVoidMethod(hostClass, onOutput, bytes, (jboolean)trace);
        if (e->ExceptionCheck()) e->ExceptionClear();
        e->DeleteLocalRef(bytes);
    }

    bool input(void *, std::string &line)
    {
        JNIEnv *e = env();
        if (e == NULL) return false;
        jbyteArray bytes = (jbyteArray)e->CallStaticObjectMethod(hostClass, onInput);
        if (e->ExceptionCheck()) { e->ExceptionClear(); return false; }
        if (bytes == NULL) return false;
        jsize length = e->GetArrayLength(bytes);
        line.resize((size_t)length);
        if (length > 0) e->GetByteArrayRegion(bytes, 0, length, (jbyte *)&line[0]);
        e->DeleteLocalRef(bytes);
        return true;
    }

    // ADDRESS ANDROID: Java answers with the return code, a line end, and
    // the reply text
    int command(void *, const char *text, size_t length, std::string &reply)
    {
        JNIEnv *e = env();
        if (e == NULL) return -1;
        jbyteArray bytes = e->NewByteArray((jsize)length);
        if (bytes == NULL) { e->ExceptionClear(); return -1; }
        e->SetByteArrayRegion(bytes, 0, (jsize)length, (const jbyte *)text);
        jbyteArray answer = (jbyteArray)e->CallStaticObjectMethod(hostClass, onCommand, bytes);
        e->DeleteLocalRef(bytes);
        if (e->ExceptionCheck()) { e->ExceptionClear(); return -1; }
        if (answer == NULL) return -1;
        jsize size = e->GetArrayLength(answer);
        std::string all((size_t)size, '\0');
        if (size > 0) e->GetByteArrayRegion(answer, 0, size, (jbyte *)&all[0]);
        e->DeleteLocalRef(answer);
        size_t end = all.find('\n');
        reply = end == std::string::npos ? "" : all.substr(end + 1);
        return atoi(all.substr(0, end).c_str());
    }

    std::string text(JNIEnv *e, jstring s)
    {
        const char *chars = e->GetStringUTFChars(s, NULL);
        std::string value(chars == NULL ? "" : chars);
        if (chars != NULL) e->ReleaseStringUTFChars(s, chars);
        return value;
    }

    jstring nativePrepare(JNIEnv *e, jclass, jstring filesDir)
    {
        return e->NewStringUTF(orxhost_prepare(text(e, filesDir).c_str()).c_str());
    }

    jint nativeRun(JNIEnv *e, jclass, jstring program)
    {
        OrxHostIO io = { output, input, command, NULL };
        std::string result;
        std::string name = text(e, program);
        LOG("run %s", name.c_str());
        int rc = orxhost_run(name.c_str(), io, result);
        LOG("run %s ended rc=%d", name.c_str(), rc);
        return rc;
    }

    void nativeHalt(JNIEnv *, jclass)
    {
        orxhost_halt();
    }

    const JNINativeMethod natives[] =
    {
        { "nativePrepare", "(Ljava/lang/String;)Ljava/lang/String;", (void *)nativePrepare },
        { "nativeRun",     "(Ljava/lang/String;)I",                  (void *)nativeRun },
        { "nativeHalt",    "()V",                                    (void *)nativeHalt },
    };
}


extern "C" JNIEXPORT jint JNICALL JNI_OnLoad(JavaVM *javaVM, void *)
{
    vm = javaVM;
    JNIEnv *e = NULL;
    if (vm->GetEnv((void **)&e, JNI_VERSION_1_6) != JNI_OK)
    {
        return JNI_ERR;
    }
    jclass local = e->FindClass(HOST_CLASS);
    if (local == NULL)
    {
        LOG("class " HOST_CLASS " not found");
        return JNI_ERR;
    }
    hostClass = (jclass)e->NewGlobalRef(local);
    onOutput = e->GetStaticMethodID(hostClass, "onOutput", "([BZ)V");
    onInput = e->GetStaticMethodID(hostClass, "onInput", "()[B");
    onCommand = e->GetStaticMethodID(hostClass, "onCommand", "([B)[B");
    if (onOutput == NULL || onInput == NULL || onCommand == NULL)
    {
        LOG("onOutput([BZ)V, onInput()[B or onCommand([B)[B missing in " HOST_CLASS);
        return JNI_ERR;
    }
    if (e->RegisterNatives(hostClass, natives, sizeof(natives) / sizeof(natives[0])) != JNI_OK)
    {
        LOG("RegisterNatives failed for " HOST_CLASS);
        return JNI_ERR;
    }
    pthread_key_create(&attachedKey, detach);
    LOG("orxhost loaded");
    return JNI_VERSION_1_6;
}
