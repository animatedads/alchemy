// expect PATTERN 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

int main(void) { @autoreleasepool {
[NSRegularExpression regularExpressionWithPattern:@"(" options:0 error:NULL];
} return 0; }
