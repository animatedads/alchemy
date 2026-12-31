// expect CHARACTERS_PTR 11 arc
#import <Foundation/Foundation.h>
#include <pthread.h>
#include <signal.h>
#include <time.h>
#include <unistd.h>
#include <dispatch/dispatch.h>
#include <mach/mach_time.h>
#include <malloc/malloc.h>
#import <objc/runtime.h>
int main(void) { const UniChar *p = CFStringGetCharactersPtr(CFSTR("a")); printf("%d\n", p == NULL); return 0; }
