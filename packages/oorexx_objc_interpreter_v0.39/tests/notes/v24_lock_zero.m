// expect PTHREAD 12 arc
#import <Foundation/Foundation.h>
#include <pthread.h>
#include <signal.h>
#include <time.h>
#include <unistd.h>
#include <dispatch/dispatch.h>
#include <mach/mach_time.h>
#include <malloc/malloc.h>
#import <objc/runtime.h>
int main(void) { static pthread_mutex_t m;
pthread_mutex_lock(&m); return 0; }
