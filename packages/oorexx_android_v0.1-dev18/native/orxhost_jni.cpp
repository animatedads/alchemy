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
    jmethodID onWebEval = NULL;       // static byte[] onWebEval(byte[] script): "+value" or "-reason"
    jmethodID onWebNext = NULL;       // static byte[] onWebNext(int ms): a record, or null
    jmethodID onAndroidBatch = NULL;  // static byte[] onAndroidBatch(byte[] batch): "+answers" or "-reason"
    jmethodID onAndroidNext = NULL;   // static byte[] onAndroidNext(int ms): a record, or null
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

    // bytes to Java, bytes back; false when Java threw or answered null
    bool roundTrip(jmethodID method, const char *data, size_t length, std::string &answer)
    {
        JNIEnv *e = env();
        if (e == NULL) return false;
        jbyteArray bytes = e->NewByteArray((jsize)length);
        if (bytes == NULL) { e->ExceptionClear(); return false; }
        e->SetByteArrayRegion(bytes, 0, (jsize)length, (const jbyte *)data);
        jbyteArray back = (jbyteArray)e->CallStaticObjectMethod(hostClass, method, bytes);
        e->DeleteLocalRef(bytes);
        if (e->ExceptionCheck()) { e->ExceptionClear(); return false; }
        if (back == NULL) return false;
        jsize size = e->GetArrayLength(back);
        answer.assign((size_t)size, '\0');
        if (size > 0) e->GetByteArrayRegion(back, 0, size, (jbyte *)&answer[0]);
        e->DeleteLocalRef(back);
        return true;
    }

    // JavaScript in the app's web view: Java answers "+" and the value, or
    // "-" and why it could not
    bool webEval(void *, const char *script, size_t length, std::string &result)
    {
        std::string answer;
        if (!roundTrip(onWebEval, script, length, answer) || answer.empty())
        {
            result = "no answer from the web view";
            return false;
        }
        result = answer.substr(1);
        return answer[0] == '+';
    }

    bool webNext(void *, int ms, std::string &record)
    {
        JNIEnv *e = env();
        if (e == NULL) return false;
        jbyteArray back = (jbyteArray)e->CallStaticObjectMethod(hostClass, onWebNext, (jint)ms);
        if (e->ExceptionCheck()) { e->ExceptionClear(); return false; }
        if (back == NULL) return false;
        jsize size = e->GetArrayLength(back);
        record.assign((size_t)size, '\0');
        if (size > 0) e->GetByteArrayRegion(back, 0, size, (jbyte *)&record[0]);
        e->DeleteLocalRef(back);
        return true;
    }

    // .Android's operations: Java answers "+" and the answers, or "-" and why not
    bool androidBatch(void *, const char *batch, size_t length, std::string &answers)
    {
        std::string answer;
        if (!roundTrip(onAndroidBatch, batch, length, answer) || answer.empty())
        {
            answers = "no answer from the app";
            return false;
        }
        answers = answer.substr(1);
        return answer[0] == '+';
    }

    bool androidNext(void *, int ms, std::string &record)
    {
        JNIEnv *e = env();
        if (e == NULL) return false;
        jbyteArray back = (jbyteArray)e->CallStaticObjectMethod(hostClass, onAndroidNext, (jint)ms);
        if (e->ExceptionCheck()) { e->ExceptionClear(); return false; }
        if (back == NULL) return false;
        jsize size = e->GetArrayLength(back);
        record.assign((size_t)size, '\0');
        if (size > 0) e->GetByteArrayRegion(back, 0, size, (jbyte *)&record[0]);
        e->DeleteLocalRef(back);
        return true;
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

    jint nativeRun(JNIEnv *e, jclass, jstring program, jstring directory, jstring argument)
    {
        OrxHostIO io = { output, input, command, webEval, webNext, androidBatch, androidNext, NULL };
        std::string result;
        std::string name = text(e, program);
        std::string dir = text(e, directory);
        std::string arg = text(e, argument);
        LOG("run %s in [%s]", name.c_str(), dir.c_str());
        int rc = orxhost_run(name.c_str(), dir.c_str(), arg.c_str(), io, result);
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
        { "nativeRun",     "(Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;)I", (void *)nativeRun },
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
    onWebEval = e->GetStaticMethodID(hostClass, "onWebEval", "([B)[B");
    onWebNext = e->GetStaticMethodID(hostClass, "onWebNext", "(I)[B");
    onAndroidBatch = e->GetStaticMethodID(hostClass, "onAndroidBatch", "([B)[B");
    onAndroidNext = e->GetStaticMethodID(hostClass, "onAndroidNext", "(I)[B");
    if (onOutput == NULL || onInput == NULL || onCommand == NULL || onWebEval == NULL || onWebNext == NULL
        || onAndroidBatch == NULL || onAndroidNext == NULL)
    {
        LOG("a callback (onOutput, onInput, onCommand, onWebEval, onWebNext, onAndroidBatch, onAndroidNext) is missing in " HOST_CLASS);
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
