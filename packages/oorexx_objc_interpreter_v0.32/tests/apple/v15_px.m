#import <Foundation/Foundation.h>
@interface C : NSObject @property (nonatomic, strong) NSMutableArray *a; @property (nonatomic, strong) NSMutableSet *s; @end
@implementation C @end
@interface W : NSObject @end
@implementation W - (void)observeValueForKeyPath:(NSString *)k ofObject:(id)o change:(NSDictionary *)c context:(void *)x { id n = c[@"new"]; if ([n isKindOfClass:[NSSet class]]) n = [[n allObjects] sortedArrayUsingSelector:@selector(compare:)]; printf("%s kind %d new %s\n", k.UTF8String, [c[@"kind"] intValue], [n componentsJoinedByString:@"+"].UTF8String); } @end
int main(void) { @autoreleasepool { C *c = [C new]; c.a = [@[@3, @1, @2] mutableCopy]; c.s = [NSMutableSet setWithObjects:@1, @2, nil]; W *w = [W new]; [c addObserver:w forKeyPath:@"a" options:1 context:NULL]; [c addObserver:w forKeyPath:@"s" options:1 context:NULL];
 NSMutableArray *a = [c mutableArrayValueForKey:@"a"]; [a replaceObjectsAtIndexes:[NSIndexSet indexSetWithIndexesInRange:NSMakeRange(0, 2)] withObjects:@[@8, @9]]; printf("%s\n", [c.a componentsJoinedByString:@","].UTF8String); [a removeObject:@9 inRange:NSMakeRange(0, 3)]; printf("%s\n", [c.a componentsJoinedByString:@","].UTF8String);
 NSMutableSet *s = [c mutableSetValueForKey:@"s"]; [s filterUsingPredicate:[NSPredicate predicateWithFormat:@"SELF > 1"]]; [s setSet:[NSSet setWithObject:@7]]; printf("%lu %d\n", (unsigned long)c.s.count, [c.s containsObject:@7]); [c removeObserver:w forKeyPath:@"a"]; [c removeObserver:w forKeyPath:@"s"]; } return 0; }
