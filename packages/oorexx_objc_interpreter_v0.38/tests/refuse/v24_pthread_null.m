// expect NULL_CALL 11 arc
#import <Foundation/Foundation.h>
#include <pthread.h>
#include <signal.h>
#include <time.h>
#include <unistd.h>
#include <dispatch/dispatch.h>
#include <mach/mach_time.h>
#include <malloc/malloc.h>
#import <objc/runtime.h>
int main(void) { pthread_t t; void *(*f)(void *) = NULL; pthread_create(&t, NULL, f, NULL); return 0; }
