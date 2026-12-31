// expect JSON_NUMBER 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

int main(void) { @autoreleasepool {
[NSJSONSerialization JSONObjectWithData:[@"[123456789012345678901234]" dataUsingEncoding:4] options:0 error:NULL];
} return 0; }
