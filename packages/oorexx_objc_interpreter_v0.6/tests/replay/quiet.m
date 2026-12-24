#import <Foundation/Foundation.h>
#import <objc/runtime.h>
typedef struct { int x; int y; } Spot;
@interface Node : NSObject { @public Spot spot; int *watch; }
@property (weak) id near; @property (strong) id far; @property (copy) void (^job)(void);
@end
@implementation Node
- (void)moveTo:(int)n { spot.x = n; spot.y = n + 1; }
@end
static char key;
int main() { @autoreleasepool {
  Node *a = [Node new]; int seen = 1; a->watch = &seen;
  seen = 2;
  seen = 3;
  Spot *p = &a->spot;
  p->x = 40;
  p->y = 41;
  [a moveTo:7];
  { NSObject *gone = [NSObject new];
    a.near = gone;
    seen = 4;
  }
  seen = 5;
  __block NSObject *held = [NSObject new];
  void (^b)(void) = ^{ held = nil; };
  a.job = b;
  seen = 6;
  held = [NSObject new];
  seen = 7;
  held = nil;
  seen = 8;
  NSObject *tag = [NSObject new];
  objc_setAssociatedObject(a, &key, tag, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
  seen = 9;
  objc_setAssociatedObject(a, &key, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
  seen = 10;
  a.job = nil;
  printf("%d %d %d\n", seen, a->spot.x, a.near == nil);
} return 0; }
