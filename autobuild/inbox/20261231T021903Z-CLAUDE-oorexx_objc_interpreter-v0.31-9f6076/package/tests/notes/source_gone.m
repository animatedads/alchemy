// expect SOURCE_GONE 4
#import <Foundation/Foundation.h>
int main(void) { @autoreleasepool { dispatch_queue_t q = dispatch_queue_create("a", NULL);
  { dispatch_source_t t = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, q); dispatch_source_set_timer(t, DISPATCH_TIME_NOW, NSEC_PER_SEC, 0); dispatch_source_set_event_handler(t, ^{ NSLog(@"x"); }); dispatch_resume(t); }
} return 0; }
