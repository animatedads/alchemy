// expect DATA_RACE 3
#import <Foundation/Foundation.h>
int main(void) { @autoreleasepool { __block int n = 0; dispatch_queue_t q = dispatch_queue_create("q", 0); dispatch_suspend(q); dispatch_async(q, ^{ n++; }); dispatch_resume(q); n = 4; dispatch_sync(q, ^{}); printf("%d\n", n); } return 0; }
