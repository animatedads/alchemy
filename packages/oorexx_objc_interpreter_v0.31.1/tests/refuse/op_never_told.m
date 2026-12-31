// expect DEADLOCK 4
#import <Foundation/Foundation.h>
@interface A : NSOperation @end @implementation A { BOOL _f; } - (BOOL)isFinished { return _f; } - (void)start { _f = YES; } @end
int main(void) { @autoreleasepool { NSOperationQueue *q = [NSOperationQueue new]; [q addOperation:[A new]]; [q waitUntilAllOperationsAreFinished]; } return 0; }
