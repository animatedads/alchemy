// expect URL_CHARACTERS 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

int main(void) { @autoreleasepool {
[NSURL URLWithString:@"http://a.b/c d"];
} return 0; }
