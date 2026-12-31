#import <Foundation/Foundation.h>
#import <objc/runtime.h>
#include <stdio.h>
static void runBlock(__strong void (^*b)(void)) { (*b)(); }
#define CAT_(a, b) a##b
#define CAT(a, b) CAT_(a, b)
#define onExit __strong void (^CAT(ex, __LINE__))(void) __attribute__((cleanup(runBlock), unused)) = ^
#define guard(c) if (c) {} else
static int f(int n) { onExit { printf("exit %d\n", n); }; guard(n > 0) { printf("neg "); return -1; } for (int i = 0; i < 2; i++) { onExit { printf("loop %d ", i); }; if (i == n) break; printf("body%d ", i); } return n * 2; }
int main(void) { @autoreleasepool { printf("%d\n", f(1)); printf("%d\n", f(0)); printf("%d\n", f(5)); } return 0; }
