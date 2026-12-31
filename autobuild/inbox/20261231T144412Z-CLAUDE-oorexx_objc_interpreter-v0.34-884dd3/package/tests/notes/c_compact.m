// expect COMPACT 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

int main(void) { @autoreleasepool {
[[NSPointerArray weakObjectsPointerArray] compact];
} return 0; }
