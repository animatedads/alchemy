// expect DEADLOCK 13 arc
#import <Foundation/Foundation.h>
#include <pthread.h>
#include <signal.h>
#include <time.h>
#include <unistd.h>
#include <dispatch/dispatch.h>
#include <mach/mach_time.h>
#include <malloc/malloc.h>
#import <objc/runtime.h>
static pthread_mutex_t a = PTHREAD_MUTEX_INITIALIZER, b = PTHREAD_MUTEX_INITIALIZER; static void *t1(void *x) { pthread_mutex_lock(&a); usleep(10);
pthread_mutex_lock(&b); return NULL; } static void *t2(void *x) { pthread_mutex_lock(&b); usleep(10); 
pthread_mutex_lock(&a); return NULL; } int main(void) { pthread_t p, q; pthread_create(&p, NULL, t1, NULL); pthread_create(&q, NULL, t2, NULL); pthread_join(p, NULL); pthread_join(q, NULL); return 0; }
