#import <Foundation/Foundation.h>
@interface Oops : NSException @end
@implementation Oops - (void)dealloc { printf("oops gone\n"); } @end
@interface R : NSObject @end
@implementation R - (void)dealloc { printf("r gone\n"); } @end
static void f(int d) { @autoreleasepool { R *r = [R new]; (void)r; if (d == 0) @throw [Oops exceptionWithName:@"O" reason:@"deep" userInfo:nil]; f(d - 1); } }
int main(void) {
  @autoreleasepool {
    for (int i = 0; i < 2; i++) @autoreleasepool { @try { f(1); } @catch (Oops *e) { printf("%s\n", e.reason.UTF8String); } printf("in\n"); }
    @try { @try { @throw [[Oops alloc] initWithName:@"A" reason:@"a" userInfo:nil]; } @catch (NSException *e) { @throw; } } @catch (NSException *e) { printf("again %s\n", e.name.UTF8String); }
    @try { @try { @throw [[Oops alloc] initWithName:@"B" reason:@"b" userInfo:nil]; } @catch (NSException *e) { @throw e; } } @catch (NSException *e) { printf("again %s\n", e.name.UTF8String); }
  }
  printf("end\n"); return 0;
}
