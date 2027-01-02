// expect CANCEL_HANDLER 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

int main(void) { @autoreleasepool {
NSProgress *p = [NSProgress progressWithTotalUnitCount:1]; p.cancellationHandler = ^{ }; [p cancel];
} return 0; }
