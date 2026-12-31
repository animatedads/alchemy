#import <Foundation/Foundation.h>
@interface R : NSObject { int n; } - (id)init:(int)k; @end
@implementation R - (id)init:(int)k { self = [super init]; n = k; return self; } - (void)dealloc { printf("r%d gone\n", n); [super dealloc]; } @end
static void f(int d) { @autoreleasepool { [[[R alloc] init:d] autorelease]; if (d == 0) [NSException raise:@"O" format:@"deep"]; f(d - 1); printf("never\n"); } }
int main(void) {
  NSAutoreleasePool *p = [[NSAutoreleasePool alloc] init];
  @try { f(2); } @catch (NSException *e) { printf("%s\n", e.reason.UTF8String); } [[[R alloc] init:9] autorelease]; printf("in\n");
  [p release]; printf("end\n"); return 0;
}
