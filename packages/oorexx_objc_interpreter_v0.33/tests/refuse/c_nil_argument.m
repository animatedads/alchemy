// expect NIL_ARGUMENT 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

int main(void) { @autoreleasepool {
id n = nil; [@"abc" componentsSeparatedByCharactersInSet:n];
} return 0; }
