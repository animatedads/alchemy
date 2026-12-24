#import <Foundation/Foundation.h>
#import <objc/runtime.h>
@interface A : NSObject
@property int n; @property (copy) NSString *s;
- (NSString *)hi; - (NSString *)yo;
@end
@implementation A
- (NSString *)hi { return @"hi"; } - (NSString *)yo { return @"yo"; }
@end
@interface W : NSObject @end
@implementation W
- (void)observeValueForKeyPath:(NSString *)k ofObject:(id)o change:(NSDictionary *)c context:(void *)x { printf("%s %s->%s\n", [k UTF8String], [[c[NSKeyValueChangeOldKey] description] UTF8String], [[c[NSKeyValueChangeNewKey] description] UTF8String]); }
- (void)got:(NSNotification *)n { printf("got %s %s\n", [n.name UTF8String], [[n.userInfo[@"k"] description] UTF8String]); }
@end
static char key;
int twice(int x) { return 2 * x; }
int apply(int (*f)(int), int x) { return f(x); }
int main() { @autoreleasepool {
  A *a = [A new]; W *w = [W new];
  [a addObserver:w forKeyPath:@"n" options:NSKeyValueObservingOptionNew | NSKeyValueObservingOptionOld context:NULL]; [a addObserver:w forKeyPath:@"s" options:NSKeyValueObservingOptionNew | NSKeyValueObservingOptionOld context:NULL];
  a.n = 5; a.n = 7; a.s = @"x"; [a setValue:@9 forKey:@"n"]; printf("%s\n", class_getName([a class]));
  [a removeObserver:w forKeyPath:@"n"]; [a removeObserver:w forKeyPath:@"s"]; a.n = 8;
  @try { [a removeObserver:w forKeyPath:@"n"]; } @catch (NSException *e) { printf("thrown\n"); }
  Method m1 = class_getInstanceMethod([A class], @selector(hi)), m2 = class_getInstanceMethod([A class], @selector(yo)); method_exchangeImplementations(m1, m2); printf("%s %s\n", [[a hi] UTF8String], [[a yo] UTF8String]);
  objc_setAssociatedObject(a, &key, @"tied", OBJC_ASSOCIATION_RETAIN_NONATOMIC); printf("%s\n", [objc_getAssociatedObject(a, &key) UTF8String]);
  [[NSNotificationCenter defaultCenter] addObserver:w selector:@selector(got:) name:@"N" object:nil]; [[NSNotificationCenter defaultCenter] postNotificationName:@"N" object:a userInfo:@{@"k": @1}]; [[NSNotificationCenter defaultCenter] removeObserver:w]; [[NSNotificationCenter defaultCenter] postNotificationName:@"N" object:a];
  int (*f)(int) = twice; printf("%d %d %d\n", f(4), apply(twice, 5), apply(&twice, 6)); char buf[8] = "abc"; buf[1] = 'X'; printf("%s %lu\n", buf, sizeof(buf));
} return 0; }
