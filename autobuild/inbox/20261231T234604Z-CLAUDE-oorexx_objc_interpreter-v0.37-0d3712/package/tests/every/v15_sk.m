#import <Foundation/Foundation.h>
@interface C : NSObject { @public NSMutableSet *_s; } @end
@implementation C + (BOOL)automaticallyNotifiesObserversForKey:(NSString *)k { return NO; } @end
@interface W : NSObject @end
@implementation W - (void)observeValueForKeyPath:(NSString *)k ofObject:(id)o change:(NSDictionary *)c context:(void *)x { printf("%s kind %d old %s new %s\n", k.UTF8String, [c[@"kind"] intValue], [[[c[@"old"] allObjects] sortedArrayUsingSelector:@selector(compare:)] componentsJoinedByString:@"+"].UTF8String, [[[c[@"new"] allObjects] sortedArrayUsingSelector:@selector(compare:)] componentsJoinedByString:@"+"].UTF8String); } @end
int main(void) { @autoreleasepool { C *c = [C new]; c->_s = [NSMutableSet setWithObjects:@1, @2, nil]; W *w = [W new]; [c addObserver:w forKeyPath:@"s" options:3 context:NULL];
 NSSet *a = [NSSet setWithObjects:@2, @3, nil]; [c willChangeValueForKey:@"s" withSetMutation:NSKeyValueUnionSetMutation usingObjects:a]; [c->_s unionSet:a]; [c didChangeValueForKey:@"s" withSetMutation:NSKeyValueUnionSetMutation usingObjects:a];
 NSSet *b = [NSSet setWithObjects:@1, @9, nil]; [c willChangeValueForKey:@"s" withSetMutation:NSKeyValueMinusSetMutation usingObjects:b]; [c->_s minusSet:b]; [c didChangeValueForKey:@"s" withSetMutation:NSKeyValueMinusSetMutation usingObjects:b];
 [c willChangeValueForKey:@"s" withSetMutation:NSKeyValueIntersectSetMutation usingObjects:b]; [c->_s intersectSet:b]; [c didChangeValueForKey:@"s" withSetMutation:NSKeyValueIntersectSetMutation usingObjects:b]; [c removeObserver:w forKeyPath:@"s"]; } return 0; }
