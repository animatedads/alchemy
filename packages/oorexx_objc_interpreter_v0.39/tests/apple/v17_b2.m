#import <Foundation/Foundation.h>
#import <objc/runtime.h>
/* messages as things: forwarding, invocations, runtime classes, associated objects, a recording proxy */
@interface Recorder : NSProxy { id _target; NSMutableArray *_log; } - (id)initWithTarget:(id)t; - (NSArray *)log; @end
@implementation Recorder
- (id)initWithTarget:(id)t { _target = t; _log = [NSMutableArray new]; return self; }
- (NSMethodSignature *)methodSignatureForSelector:(SEL)s { return [_target methodSignatureForSelector:s]; }
- (void)forwardInvocation:(NSInvocation *)i { [_log addObject:[NSString stringWithFormat:@"%@/%lu", NSStringFromSelector(i.selector), (unsigned long)i.methodSignature.numberOfArguments - 2]]; [i invokeWithTarget:_target]; }
- (NSArray *)log { return _log; }
@end
@interface Bank : NSObject @property long balance; - (long)add:(long)n fee:(double)f; - (NSString *)say:(NSString *)w; @end
@implementation Bank
- (long)add:(long)n fee:(double)f { self.balance += n - (long)(n * f); return self.balance; }
- (NSString *)say:(NSString *)w { return [w stringByAppendingFormat:@" %ld", self.balance]; }
@end
@interface Bank (Notes) @property (copy) NSString *note; @end
static char noteKey;
@implementation Bank (Notes)
- (void)setNote:(NSString *)n { objc_setAssociatedObject(self, &noteKey, n, OBJC_ASSOCIATION_COPY_NONATOMIC); }
- (NSString *)note { return objc_getAssociatedObject(self, &noteKey); }
@end
static NSString *shout(id self, SEL _cmd, NSString *w) { return [[w uppercaseString] stringByAppendingString:NSStringFromSelector(_cmd)]; }
@interface Lazy : NSObject @property (copy) NSString *late; @end
@implementation Lazy
@dynamic late;
static NSMutableDictionary *store;
static id getLate(id self, SEL s) { return store[NSStringFromSelector(s)]; }
static void setLate(id self, SEL s, id v) { store[@"late"] = v; }
+ (BOOL)resolveInstanceMethod:(SEL)s {
  if (!store) store = [NSMutableDictionary new];
  if (s == @selector(late)) return class_addMethod(self, s, (IMP)getLate, "@@:"); if (s == @selector(setLate:)) return class_addMethod(self, s, (IMP)setLate, "v@:@");
  return [super resolveInstanceMethod:s];
}
@end
int main(void) {
  @autoreleasepool {
    Bank *b = [Bank new]; id r = [[Recorder alloc] initWithTarget:b];
    [r add:100 fee:0.1]; [(Bank *)r setBalance:[(Bank *)r balance] + 5]; printf("%s\n", [[r say:@"now"] UTF8String]); printf("%s\n", [[(Recorder *)r log] componentsJoinedByString:@" "].UTF8String);
    SEL s = @selector(add:fee:); NSMethodSignature *m = [b methodSignatureForSelector:s]; NSInvocation *i = [NSInvocation invocationWithMethodSignature:m]; long n = 7; double f = 0.5; long out = 0;
    i.target = b; i.selector = s; [i setArgument:&n atIndex:2]; [i setArgument:&f atIndex:3]; [i invoke]; [i getReturnValue:&out]; printf("%ld %s %s\n", out, m.methodReturnType, [m getArgumentTypeAtIndex:3]);
    b.note = @"mine"; printf("%s\n", b.note.UTF8String);
    Class k = objc_allocateClassPair([Bank class], "LoudBank", 0); class_addMethod(k, @selector(say:), (IMP)shout, "@@:@"); objc_registerClassPair(k);
    id l = [k new]; printf("%s %s %d %s\n", [[l say:@"hey "] UTF8String], class_getName([l class]), [l isKindOfClass:[Bank class]], class_getName(class_getSuperclass(k)));
    Method a = class_getInstanceMethod([NSString class], @selector(lowercaseString)); printf("%d\n", a != NULL);
    Lazy *z = [Lazy new]; z.late = @"found"; printf("%s\n", z.late.UTF8String);
    unsigned c = 0; objc_property_t *p = class_copyPropertyList([Bank class], &c); for (unsigned j = 0; j < c; j++) printf("%s ", property_getName(p[j])); printf("%u\n", c); free(p);
    printf("%d %d\n", [b respondsToSelector:NSSelectorFromString(@"note")], [Bank instancesRespondToSelector:@selector(nothing)]);
    @try { [b performSelector:NSSelectorFromString(@"nothing:") withObject:@1]; } @catch (NSException *e) { printf("%s\n", e.name.UTF8String); }
    long (*add)(id, SEL, long, double) = (long (*)(id, SEL, long, double))[b methodForSelector:s]; printf("%ld\n", add(b, s, 10, 0));
  }
  return 0;
}
