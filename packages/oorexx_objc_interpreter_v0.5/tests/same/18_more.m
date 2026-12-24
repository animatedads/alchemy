#import <Foundation/Foundation.h>
#import <objc/runtime.h>
@interface M : NSObject
@property (copy) NSString *name; @property int age; @property (readonly) NSString *full;
+ (M *)n:(NSString *)n a:(int)a;
@end
@implementation M
+ (M *)n:(NSString *)n a:(int)a { M *m = [M new]; m.name = n; m.age = a; return m; }
- (NSString *)full { return [NSString stringWithFormat:@"%@/%d", self.name, self.age]; }
+ (NSSet *)keyPathsForValuesAffectingFull { return [NSSet setWithObjects:@"name", @"age", nil]; }
@end
@interface W : NSObject @property int hits; @end
@implementation W
- (void)observeValueForKeyPath:(NSString *)k ofObject:(id)o change:(NSDictionary *)c context:(void *)x { self.hits++; printf("[%s %s] ", [k UTF8String], [[c[NSKeyValueChangeNewKey] description] UTF8String]); }
@end
@implementation NSString (Shout)
- (NSString *)shout_uppercaseString { return [[self shout_uppercaseString] stringByAppendingString:@"!"]; }
@end
static NSString *hello(id self, SEL _cmd, NSString *w) { return [NSString stringWithFormat:@"%@ %@ %@", NSStringFromClass([self class]), NSStringFromSelector(_cmd), w]; }
int main() { @autoreleasepool {
  NSArray *a = @[[M n:@"b" a:3], [M n:@"a" a:3], [M n:@"c" a:1]];
  NSArray *s = [a sortedArrayUsingDescriptors:@[[NSSortDescriptor sortDescriptorWithKey:@"age" ascending:NO], [NSSortDescriptor sortDescriptorWithKey:@"name" ascending:YES]]];
  for (M *m in s) printf("%s ", [m.full UTF8String]); printf("\n");
  NSArray *f = [a filteredArrayUsingPredicate:[NSPredicate predicateWithBlock:^BOOL(M *m, NSDictionary *b) { return m.age > 2; }]]; printf("%lu\n", (unsigned long)f.count);
  W *w = [W new]; M *m = a[0]; [m addObserver:w forKeyPath:@"full" options:NSKeyValueObservingOptionNew context:NULL]; m.age = 4; m.name = @"bb"; [m removeObserver:w forKeyPath:@"full"]; m.age = 5; printf("%d\n", w.hits);
  method_exchangeImplementations(class_getInstanceMethod([NSString class], @selector(uppercaseString)), class_getInstanceMethod([NSString class], @selector(shout_uppercaseString)));
  class_addMethod([M class], @selector(greet:), (IMP)hello, "@@:@"); printf("%s\n", [[m performSelector:@selector(greet:) withObject:@"you"] UTF8String]);
  IMP old = method_setImplementation(class_getInstanceMethod([M class], @selector(full)), imp_implementationWithBlock(^NSString *(M *me) { return @"replaced"; })); printf("%s %s\n", [m.full UTF8String], [((NSString *(*)(id, SEL))old)(m, @selector(full)) UTF8String]);
  static char k1; objc_setAssociatedObject(m, &k1, [M n:@"tied" a:0], OBJC_ASSOCIATION_RETAIN_NONATOMIC); printf("%s\n", [[objc_getAssociatedObject(m, &k1) name] UTF8String]);
  NSData *d = [@"abc" dataUsingEncoding:NSUTF8StringEncoding]; const unsigned char *by = d.bytes; printf("%lu %d %s\n", (unsigned long)d.length, by[1], [[[NSString alloc] initWithData:d encoding:NSUTF8StringEncoding] UTF8String]);
  NSMutableData *md = [NSMutableData dataWithBytes:"xy" length:2]; [md appendData:d]; printf("%lu %d\n", (unsigned long)md.length, [md isEqualToData:d]);
  NSValue *v = [NSValue valueWithRange:NSMakeRange(2, 5)]; printf("%lu\n", (unsigned long)[v rangeValue].length);
  id tok = [[NSNotificationCenter defaultCenter] addObserverForName:@"Go" object:nil queue:nil usingBlock:^(NSNotification *n) { printf("go %s\n", [[n.object full] UTF8String]); }]; [[NSNotificationCenter defaultCenter] postNotificationName:@"Go" object:a[1]]; [[NSNotificationCenter defaultCenter] removeObserver:tok]; [[NSNotificationCenter defaultCenter] postNotificationName:@"Go" object:nil];
  printf("%.1f\n", [[NSDate dateWithTimeIntervalSince1970:10] timeIntervalSinceDate:[NSDate dateWithTimeIntervalSince1970:7.5]]);
} printf("\n"); return 0; }
