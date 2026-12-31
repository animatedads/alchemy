#import <Foundation/Foundation.h>
#import <objc/runtime.h>
@interface Plain : NSObject
@property (weak) id near; @property (strong) Plain *next;
@end
@implementation Plain
- (int)walk { int n = 1; n = n + 1; return n; }
@end
static char key;
int main() { @autoreleasepool {
  Plain *a = [Plain new]; int n = 0;
  { NSObject *gone = [NSObject new];
    a.near = gone;
    n = 1;
  }
  n = 2;
  a.next = [Plain new];
  n = 3;
  n += [a.next walk];
  n += [[a next] walk];
  NSObject *tag = [NSObject new];
  objc_setAssociatedObject(a, &key, tag, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
  n = n + 1;
  objc_setAssociatedObject(a, &key, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
  n = n + 1;
  Plain *w = a.next; a.next = nil;
  n += [w walk];
  printf("%d %d\n", n, a.near == nil);
} return 0; }
