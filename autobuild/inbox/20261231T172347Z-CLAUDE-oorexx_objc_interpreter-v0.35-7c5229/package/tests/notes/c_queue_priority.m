// expect QUEUE_PRIORITY 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

int main(void) { @autoreleasepool {
[NSOperation new].queuePriority = NSOperationQueuePriorityHigh;
} return 0; }
