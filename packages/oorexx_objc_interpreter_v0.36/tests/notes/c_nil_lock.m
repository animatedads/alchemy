// expect NIL_LOCK 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

int main(void) { @autoreleasepool {
id x = nil; @synchronized (x) { }
} return 0; }
