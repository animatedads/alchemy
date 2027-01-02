#import <Foundation/Foundation.h>
@interface Wheel : NSObject
@property (nonatomic, strong) NSNumber *pressure;
@end
@implementation Wheel
@end
@interface Car : NSObject
@property (nonatomic, strong) Wheel *spare;
@property (nonatomic, strong) NSMutableSet *tags;
@property (nonatomic, readonly) NSString *state;
@property (nonatomic, readonly) NSString *report;
@end
@implementation Car
+ (NSSet *)keyPathsForValuesAffectingState { return [NSSet setWithObject:@"spare.pressure"]; }
+ (NSSet *)keyPathsForValuesAffectingReport { return [NSSet setWithObject:@"state"]; }
- (NSString *)state { return self.spare.pressure.intValue > 20 ? @"full" : @"flat"; }
- (NSString *)report { return [@"spare is " stringByAppendingString:self.state]; }
@end
@interface Look : NSObject
@property (nonatomic) int n;
@end
@implementation Look
- (void)observeValueForKeyPath:(NSString *)k ofObject:(id)o change:(NSDictionary *)c context:(void *)x {
  self.n++; id v = c[NSKeyValueChangeNewKey], w = c[NSKeyValueChangeOldKey];
  if ([v isKindOfClass:[NSSet class]]) v = [[v allObjects] sortedArrayUsingSelector:@selector(compare:)]; if ([w isKindOfClass:[NSSet class]]) w = [[w allObjects] sortedArrayUsingSelector:@selector(compare:)];
  printf("%s kind %d: %s -> %s\n", k.UTF8String, [c[NSKeyValueChangeKindKey] intValue], ([w isKindOfClass:[NSArray class]] ? [w componentsJoinedByString:@"+"] : [w description]).UTF8String, ([v isKindOfClass:[NSArray class]] ? [v componentsJoinedByString:@"+"] : [v description]).UTF8String);
}
@end
int main(void) { @autoreleasepool {
  Car *c = [Car new]; Look *l = [Look new]; NSKeyValueObservingOptions b = NSKeyValueObservingOptionNew | NSKeyValueObservingOptionOld;
  Wheel *a = [Wheel new], *z = [Wheel new]; a.pressure = @30; z.pressure = @10; c.spare = a;
  [c addObserver:l forKeyPath:@"report" options:b context:NULL];
  a.pressure = @5; c.spare = z; a.pressure = @50; z.pressure = @40; printf("%d\n", l.n);
  [c removeObserver:l forKeyPath:@"report"]; z.pressure = @1; printf("%d\n", l.n);
  c.tags = [NSMutableSet setWithObject:@"red"]; [c addObserver:l forKeyPath:@"tags" options:b context:NULL];
  NSMutableSet *t = [c mutableSetValueForKey:@"tags"]; [t addObject:@"fast"]; [t removeObject:@"red"]; [t unionSet:[NSSet setWithObjects:@"old", @"fast", nil]];
  printf("%lu %d\n", (unsigned long)c.tags.count, l.n); [c removeObserver:l forKeyPath:@"tags"];
} return 0; }
