// expect DEALLOC 6 mrc
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

int main(void) { @autoreleasepool {
NSObject *o = [NSObject new]; [o dealloc];
} return 0; }
