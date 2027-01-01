// expect STRFTIME 11 arc
#import <Foundation/Foundation.h>
#include <pthread.h>
#include <signal.h>
#include <time.h>
#include <unistd.h>
#include <dispatch/dispatch.h>
#include <mach/mach_time.h>
#include <malloc/malloc.h>
#import <objc/runtime.h>
int main(void) { time_t t = 0; struct tm m; char b[4]; gmtime_r(&t, &m); size_t n = strftime(b, sizeof b, "%Y-%m", &m); printf("%zu\n", n); return 0; }
