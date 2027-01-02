#import <Foundation/Foundation.h>
/* observers of many kinds: KVO on lists and paths, dependent keys, manual telling, notifications by queue and block, bindings */
@interface Person : NSObject @property (copy) NSString *first, *last; @property (readonly) NSString *full; @property (nonatomic) int age; @property (strong) Person *boss; @end
@implementation Person
+ (NSSet *)keyPathsForValuesAffectingFull { return [NSSet setWithObjects:@"first", @"last", nil]; }
- (NSString *)full { return [NSString stringWithFormat:@"%@ %@", _first, _last]; }
+ (BOOL)automaticallyNotifiesObserversOfAge { return NO; }
- (void)setAge:(int)a { if (a == _age) return; [self willChangeValueForKey:@"age"]; _age = a; [self didChangeValueForKey:@"age"]; }
@end
@interface Team : NSObject { NSMutableArray *_members; } @property (readonly) NSArray *members; - (void)insertObject:(Person *)p inMembersAtIndex:(NSUInteger)i; - (void)removeObjectFromMembersAtIndex:(NSUInteger)i; @end
@implementation Team
- (id)init { if ((self = [super init])) _members = [NSMutableArray new]; return self; } - (NSArray *)members { return _members; }
- (void)insertObject:(Person *)p inMembersAtIndex:(NSUInteger)i { [_members insertObject:p atIndex:i]; } - (void)removeObjectFromMembersAtIndex:(NSUInteger)i { [_members removeObjectAtIndex:i]; }
@end
static int one, two;
@interface Log : NSObject @property (strong) NSMutableArray *rows; @end
@implementation Log
- (id)init { if ((self = [super init])) _rows = [NSMutableArray new]; return self; }
- (void)observeValueForKeyPath:(NSString *)k ofObject:(id)o change:(NSDictionary *)c context:(void *)x {
  if (x == &one) printf("%s: %s -> %s%s\n", k.UTF8String, [[c[NSKeyValueChangeOldKey] description] UTF8String] ?: "-", [[c[NSKeyValueChangeNewKey] description] UTF8String] ?: "-", c[NSKeyValueChangeNotificationIsPriorKey] ? " (before)" : "");
  else if (x == &two) printf("%s kind %d at %lu, %lu now\n", k.UTF8String, [c[NSKeyValueChangeKindKey] intValue], (unsigned long)[c[NSKeyValueChangeIndexesKey] firstIndex], (unsigned long)[[o valueForKeyPath:k] count]);
  else [super observeValueForKeyPath:k ofObject:o change:c context:x];
}
@end
int main(void) {
  @autoreleasepool {
    Log *l = [Log new]; Person *p = [Person new], *b = [Person new]; p.first = @"Ann"; p.last = @"Lee"; b.first = @"Bo"; b.last = @"Ray"; NSKeyValueObservingOptions both = NSKeyValueObservingOptionNew | NSKeyValueObservingOptionOld;
    [p addObserver:l forKeyPath:@"full" options:both | NSKeyValueObservingOptionInitial context:&one]; p.first = @"Amy"; [p setValue:@"Low" forKey:@"last"]; [p removeObserver:l forKeyPath:@"full" context:&one]; p.first = @"Zed";
    [p addObserver:l forKeyPath:@"age" options:both | NSKeyValueObservingOptionPrior context:&one]; p.age = 30; p.age = 30; p.age = 31; [p removeObserver:l forKeyPath:@"age"];
    p.boss = b; [p addObserver:l forKeyPath:@"boss.last" options:both context:&one]; b.last = @"Roy"; Person *c = [Person new]; c.last = @"Cox"; p.boss = c; b.last = @"unseen"; c.last = @"Cey"; p.boss = nil; [p removeObserver:l forKeyPath:@"boss.last"];
    Team *t = [Team new]; [t addObserver:l forKeyPath:@"members" options:both context:&two]; NSMutableArray *m = [t mutableArrayValueForKey:@"members"]; [m addObject:p]; [m addObject:b]; [m removeObjectAtIndex:0]; [t insertObject:c inMembersAtIndex:0]; [t removeObserver:l forKeyPath:@"members"]; printf("%s\n", [[t valueForKeyPath:@"members.last"] componentsJoinedByString:@","].UTF8String);
    NSNotificationCenter *n = [NSNotificationCenter defaultCenter]; __block int got = 0; id tok = [n addObserverForName:@"X" object:nil queue:nil usingBlock:^(NSNotification *q) { got += [q.userInfo[@"n"] intValue]; }]; [n postNotificationName:@"X" object:p userInfo:@{@"n": @3}]; [n postNotificationName:@"Y" object:nil]; [n postNotificationName:@"X" object:nil userInfo:@{@"n": @4}]; [n removeObserver:tok]; [n postNotificationName:@"X" object:nil userInfo:@{@"n": @100}]; printf("%d\n", got);
    @try { [p removeObserver:l forKeyPath:@"age"]; } @catch (NSException *e) { printf("%s\n", e.name.UTF8String); }
  }
  return 0;
}
