#import <Foundation/Foundation.h>
@interface Oops : NSException @end
@implementation Oops - (void)dealloc { printf("oops gone\n"); } @end
@interface A : NSObject @property (strong) A *next; - (A *)me; - (id)boom; + (A *)make; @end
@implementation A
+ (A *)make { return [A new]; }
- (A *)me { return self; }
- (id)boom { @throw [[Oops alloc] initWithName:@"O" reason:@"r" userInfo:nil]; }
- (void)dealloc { printf("a gone\n"); }
@end
int main(void) {
  @autoreleasepool {
    A *k = [A new]; k.next = [A new];
    @try { [[k me] boom]; } @catch (Oops *e) { printf("1 %s\n", e.reason.UTF8String); }
    @try { [k.next boom]; } @catch (Oops *e) { printf("2\n"); }
    @try { [[A make] boom]; } @catch (id e) { printf("3\n"); }
    @try { NSArray *a = @[[A new], [k boom]]; (void)a; } @catch (id e) { printf("4\n"); }
    @try { @try { [[A new] boom]; } @finally { printf("f\n"); } } @catch (id e) { printf("5\n"); }
    k.next = nil; printf("next nil\n"); k = nil; printf("k nil\n");
  }
  printf("end\n"); return 0;
}
