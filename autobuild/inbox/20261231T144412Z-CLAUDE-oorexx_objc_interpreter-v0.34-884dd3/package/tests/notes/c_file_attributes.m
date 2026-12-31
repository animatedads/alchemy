// expect FILE_ATTRIBUTES 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

int main(void) { @autoreleasepool {
NSString *p = [NSTemporaryDirectory() stringByAppendingPathComponent:@"q"]; [@"a" writeToFile:p atomically:YES encoding:4 error:NULL]; [[NSFileManager defaultManager] attributesOfItemAtPath:p error:NULL];
} return 0; }
