// expect OPERATION_KEY 4
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
@interface A : NSOperation @end @implementation A { BOOL f; } - (BOOL)isFinished { return f; } - (void)start { [self willChangeValueForKey:@"finished"]; f = YES; [self didChangeValueForKey:@"finished"]; } @end
int main(void) { @autoreleasepool {
NSOperationQueue *q = [NSOperationQueue new]; [q addOperation:[A new]]; [q waitUntilAllOperationsAreFinished];
} return 0; }
