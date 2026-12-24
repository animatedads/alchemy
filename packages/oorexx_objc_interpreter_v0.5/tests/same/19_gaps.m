#import <Foundation/Foundation.h>
#import <objc/runtime.h>
#if defined(__OBJC__) && defined(NOPE)
#define W 1
#elif !defined(NOPE) && (2 > 1) && 3 != 4
#define W 2
#else
#define W 3
#endif
struct S { char c; int a[3]; }; struct U { char c; struct S s; }; struct T { char c; short s[3]; char d; };
@interface D : NSObject @property int k; @end
@implementation D - (void)dealloc { printf("-%d ", _k); } @end
static char key;
int main() { @autoreleasepool {
  printf("%d %lu %lu %lu\n", W, sizeof(struct U), sizeof(struct S), sizeof(struct T));
  { D *a = [D new]; a.k = 1; D *b = [D new]; b.k = 2; objc_setAssociatedObject(a, &key, b, OBJC_ASSOCIATION_RETAIN_NONATOMIC); b = nil; printf("tied "); }
  printf("end\n"); } return 0; }
