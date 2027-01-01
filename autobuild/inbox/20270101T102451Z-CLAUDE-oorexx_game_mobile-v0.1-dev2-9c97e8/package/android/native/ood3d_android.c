/* ood3d_android.c -- ood3d's core behind four Java calls, for Ood3dSurfaceView.  Every call comes on
 * the GL thread with its context current.  ood3d.c is unchanged (SOKOL_GLES3).
 * A proposal to lane oodialog-3d (REQ-00018479), which owns ood3d.
 * Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).  CPL 1.0. */
#include <jni.h>
#include <stdlib.h>
#include "ood3d.h"

static int running = 0;

/* a new context: what the old one held is gone, so the core begins again */
JNIEXPORT jstring JNICALL Java_com_rasenfalcon_oorexx_Ood3dSurfaceView_begin(JNIEnv *env, jclass c)
{
    (void)c;
    if (running) ood3d_shutdown();
    running = ood3d_init();
    return (*env)->NewStringUTF(env, running ? "" : ood3d_lastlog());
}

/* the batch as bytes: it is plain ASCII, and a mesh is long */
JNIEXPORT jstring JNICALL Java_com_rasenfalcon_oorexx_Ood3dSurfaceView_exec(JNIEnv *env, jclass c, jbyteArray batch)
{
    (void)c;
    jsize length = (*env)->GetArrayLength(env, batch);
    char *text = malloc((size_t)length + 1);
    if (!text) return (*env)->NewStringUTF(env, "ERR 0 batch: no memory");
    (*env)->GetByteArrayRegion(env, batch, 0, length, (jbyte *)text);
    text[length] = 0;
    jstring answer = (*env)->NewStringUTF(env, ood3d_exec(text));
    free(text);
    return answer;
}

JNIEXPORT jint JNICALL Java_com_rasenfalcon_oorexx_Ood3dSurfaceView_render(JNIEnv *env, jclass c, jint vp, jint w, jint h)
{
    (void)env; (void)c;
    return ood3d_render(vp, w, h, 0);
}

JNIEXPORT jstring JNICALL Java_com_rasenfalcon_oorexx_Ood3dSurfaceView_pick(JNIEnv *env, jclass c, jint vp, jfloat x, jfloat y, jint w, jint h)
{
    (void)c;
    return (*env)->NewStringUTF(env, ood3d_pick(vp, x, y, w, h));
}
