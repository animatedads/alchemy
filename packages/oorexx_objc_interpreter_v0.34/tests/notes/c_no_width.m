// expect NO_WIDTH 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

int main(void) { @autoreleasepool {
char s[9]; sscanf("ab", "%s", s);
} return 0; }
