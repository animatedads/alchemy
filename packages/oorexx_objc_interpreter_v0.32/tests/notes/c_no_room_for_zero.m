// expect NO_ROOM_FOR_ZERO 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

int main(void) { @autoreleasepool {
char s[2] = "ab"; printf("%c", s[0]);
} return 0; }
