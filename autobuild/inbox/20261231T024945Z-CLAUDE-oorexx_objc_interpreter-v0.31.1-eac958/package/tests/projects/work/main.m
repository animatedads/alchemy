#import "Worker.h"
#import "Net/Util.h"
#if WORK_LIMIT > 1
#define MODE "parallel"
#else
#define MODE "serial"
#endif
int main() { @autoreleasepool {
  Worker *w = [Worker new]; [w add:@"one" cost:10]; [w add:@"two" cost:20]; [w add:@"three" cost:0];
  NSDictionary *r = [w run]; for (NSString *k in [r.allKeys sortedArrayUsingSelector:@selector(compare:)]) NSLog(@"%@ %@", k, r[k]);
  NSLog(@"%s %@ %@ %@", MODE, status(204), status(404), status(99)); NSLog(@"%d", checksum("abc") == [@"abc" UTF8String][0]);
} return 0; }
