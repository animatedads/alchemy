// expect DEADLOCK 12 arc
#import <Foundation/Foundation.h>
#include <pthread.h>
#include <signal.h>
#include <time.h>
#include <unistd.h>
#include <dispatch/dispatch.h>
#include <mach/mach_time.h>
#include <malloc/malloc.h>
#import <objc/runtime.h>
static pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER; int main(void) {
pthread_mutex_lock(&m); pthread_mutex_lock(&m); return 0; }
