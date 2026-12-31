// expect SLEEP_IS_NOT_WAITING 7
#import <Foundation/Foundation.h>
int main(void) { @autoreleasepool { NSString *a = [NSMutableString stringWithString:@"x"], *b = [NSMutableString stringWithString:@"x"], *c = nil;
 if (a != b) printf("differ\n");
 if (a != b) c = a;
 dispatch_async(dispatch_get_global_queue(0, 0), ^{ printf("in\n"); });
 [NSThread sleepForTimeInterval:0.01]; printf("%d\n", c != nil);
 } return 0; }
