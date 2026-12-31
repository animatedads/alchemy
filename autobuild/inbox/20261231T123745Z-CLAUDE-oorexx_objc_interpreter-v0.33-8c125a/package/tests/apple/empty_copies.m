#import <Foundation/Foundation.h>
#define C(e) { id a = (e); id b = [a copy]; printf("%s %d %lu", [NSStringFromClass([a superclass]) length] ? #e : "", [a isEqual:b], (unsigned long)[b count]); if ([a conformsToProtocol:@protocol(NSMutableCopying)]) { id c = [a mutableCopy]; printf(" %d %lu", [a isEqual:c], (unsigned long)[c count]); } printf("\n"); }
#define L(e) { id a = (e); id b = [a copy]; printf("%s %d %lu", #e, [a isEqual:b], (unsigned long)[b length]); if ([a conformsToProtocol:@protocol(NSMutableCopying)]) { id c = [a mutableCopy]; printf(" %d %lu", [a isEqual:c], (unsigned long)[c length]); } printf("\n"); }
int main(void) { @autoreleasepool {
 C([NSArray array]) C([NSMutableArray array]) C([NSSet set]) C([NSMutableSet set]) C([NSCountedSet set]) C([[NSCountedSet alloc] init]) C([NSDictionary dictionary]) C([NSMutableDictionary dictionary]) C([NSOrderedSet orderedSet]) C([NSMutableOrderedSet orderedSet]) C([NSIndexSet indexSet]) C([NSMutableIndexSet indexSet]) C([NSHashTable weakObjectsHashTable]) C([NSMapTable strongToStrongObjectsMapTable]) C([NSPointerArray strongObjectsPointerArray])
 L([NSString string]) L([NSMutableString string]) L([NSData data]) L([NSMutableData data]) L([[NSAttributedString alloc] init]) L([[NSMutableAttributedString alloc] init]) L([[NSIndexPath alloc] init])
 NSCountedSet *s = [[NSCountedSet set] mutableCopy]; [s addObject:@1]; [s addObject:@1]; NSCountedSet *t = [s copy]; [s removeObject:@1]; printf("%lu %lu\n", (unsigned long)[s countForObject:@1], (unsigned long)[t countForObject:@1]);
 } return 0; }
