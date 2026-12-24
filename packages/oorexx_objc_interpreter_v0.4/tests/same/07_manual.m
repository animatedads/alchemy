#import <Foundation/Foundation.h>
@interface T : NSObject { NSString *n; T *kid; }
- (id)initWith:(NSString *)s; - (void)setKid:(T *)k;
@end
@implementation T
- (id)initWith:(NSString *)s { if ((self = [super init])) n = [s retain]; return self; }
- (void)setKid:(T *)k { if (kid != k) { [kid release]; kid = [k retain]; } }
- (void)dealloc { printf("-%s ", [n UTF8String]); [n release]; [kid release]; [super dealloc]; }
@end
T *lent(NSString *s) { return [[[T alloc] initWith:s] autorelease]; }
int main() {
  NSAutoreleasePool *pool = [[NSAutoreleasePool alloc] init];
  T *a = [[T alloc] initWith:@"a"], *b = [[T alloc] initWith:@"b"];
  [a setKid:b]; printf("%lu ", (unsigned long)[b retainCount]); [b release]; [a release]; printf("| ");
  T *c = lent(@"c"); [c retain];
  @autoreleasepool { lent(@"d"); printf("in "); } printf("out ");
  [pool drain]; printf("| "); [c release]; printf("\n");
  return 0;
}
