#import <Foundation/Foundation.h>
int main(void) { @autoreleasepool { NSOperationQueue *q = [NSOperationQueue new]; NSBlockOperation *a = [NSBlockOperation blockOperationWithBlock:^{ printf("a\n"); }], *b = [NSBlockOperation blockOperationWithBlock:^{ printf("b\n"); }];
 a.completionBlock = ^{ printf("ca\n"); }; b.completionBlock = ^{ printf("cb\n"); }; [b cancel]; [q addOperation:a]; [q addOperation:b]; [q waitUntilAllOperationsAreFinished]; printf("w\n"); [NSThread sleepForTimeInterval:0.05]; printf("e\n"); } return 0; }
