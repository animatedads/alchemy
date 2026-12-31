#import <Foundation/Foundation.h>
@interface M : NSObject { int _hand; } @property NSMutableArray *list; @property int n; @property int hand; @property (readonly) int twice; @end
@implementation M
- (int)twice { return self.n * 2; }
+ (NSSet *)keyPathsForValuesAffectingTwice { return [NSSet setWithObject:@"n"]; }
+ (BOOL)automaticallyNotifiesObserversForKey:(NSString *)k { if ([k isEqual:@"hand"]) return NO; return [super automaticallyNotifiesObserversForKey:k]; }
- (void)setHand:(int)h { if (h == _hand) return; [self willChangeValueForKey:@"hand"]; _hand = h; [self didChangeValueForKey:@"hand"]; }
- (int)hand { return _hand; }
- (void)put:(id)x at:(NSUInteger)i { NSIndexSet *s = [NSIndexSet indexSetWithIndex:i]; [self willChange:NSKeyValueChangeInsertion valuesAtIndexes:s forKey:@"list"]; [_list insertObject:x atIndex:i]; [self didChange:NSKeyValueChangeInsertion valuesAtIndexes:s forKey:@"list"]; }
- (void)cut:(NSUInteger)i { NSIndexSet *s = [NSIndexSet indexSetWithIndex:i]; [self willChange:NSKeyValueChangeRemoval valuesAtIndexes:s forKey:@"list"]; [_list removeObjectAtIndex:i]; [self didChange:NSKeyValueChangeRemoval valuesAtIndexes:s forKey:@"list"]; }
- (void)swap:(NSUInteger)i with:(id)x { NSIndexSet *s = [NSIndexSet indexSetWithIndex:i]; [self willChange:NSKeyValueChangeReplacement valuesAtIndexes:s forKey:@"list"]; _list[i] = x; [self didChange:NSKeyValueChangeReplacement valuesAtIndexes:s forKey:@"list"]; }
@end
@interface W : NSObject @end
@implementation W
static void show(id x) { if (!x) printf(" -"); else if ([x isKindOfClass:[NSArray class]]) printf(" (%s)", [x componentsJoinedByString:@","].UTF8String); else printf(" %s", [x description].UTF8String); }
- (void)observeValueForKeyPath:(NSString *)k ofObject:(id)o change:(NSDictionary *)c context:(void *)x {
 printf("%s kind %d prior %d", k.UTF8String, [c[NSKeyValueChangeKindKey] intValue], [c[NSKeyValueChangeNotificationIsPriorKey] boolValue]); show(c[NSKeyValueChangeOldKey]); show(c[NSKeyValueChangeNewKey]); NSIndexSet *s = c[NSKeyValueChangeIndexesKey]; if (s) printf(" at %lu", s.firstIndex); printf("\n"); }
@end
int main(void) { @autoreleasepool {
 M *m = [M new]; m.list = [@[@"a", @"b"] mutableCopy]; W *w = [W new];
 NSUInteger all = NSKeyValueObservingOptionNew | NSKeyValueObservingOptionOld | NSKeyValueObservingOptionPrior;
 for (NSString *k in @[@"n", @"hand", @"list"]) [m addObserver:w forKeyPath:k options:all context:NULL];
 m.n = 4; m.hand = 3; m.hand = 3; [m put:@"c" at:1]; [m cut:0]; [m swap:0 with:@"z"]; [m setValue:@9 forKey:@"n"];
 for (NSString *k in @[@"n", @"hand", @"list"]) [m removeObserver:w forKeyPath:k];
 m.n = 5; printf("%d %d\n", [M automaticallyNotifiesObserversForKey:@"n"], [M automaticallyNotifiesObserversForKey:@"hand"]);
} return 0; }
