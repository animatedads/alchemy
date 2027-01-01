// expect WEAK_COUNT 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

int main(void) { @autoreleasepool {
[NSHashTable weakObjectsHashTable].count;
} return 0; }
