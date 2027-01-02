#import <Foundation/Foundation.h>
int main(void) { @autoreleasepool {
  NSOperationQueue *q = [NSOperationQueue new]; __block int n = 0; q.suspended = YES; for (int i = 0; i < 3; i++) [q addOperationWithBlock:^{ @synchronized (q) { n++; } }];
  [NSThread sleepForTimeInterval:0.02]; printf("%d %lu\n", q.isSuspended, (unsigned long)q.operationCount); q.suspended = NO; [q waitUntilAllOperationsAreFinished]; printf("%d %d %lu\n", n, q.isSuspended, (unsigned long)q.operationCount);
  NSOperation *a = [NSBlockOperation blockOperationWithBlock:^{ printf("never\n"); }]; q.suspended = YES; [q addOperation:a]; [q cancelAllOperations]; q.suspended = NO; [q waitUntilAllOperationsAreFinished]; printf("%d %d\n", a.isCancelled, a.isFinished);
} return 0; }
