// expect NOTHING 0
#import <Foundation/Foundation.h>
@interface A : NSObject @end
@implementation A - (id)init { if (self = [super init]) { } return self; } - (id)initWith:(id)x { if (self = [self init]) { } return self; } @end
int main(void) { @autoreleasepool {
 A *a = [[A alloc] initWith:nil]; NSDictionary *d = @{@"b":@1, @"a":@2}; NSSet *s = [NSSet setWithArray:@[@"q", @"p"]];
 for (id k in [d.allKeys sortedArrayUsingSelector:@selector(compare:)]) printf("%s ", [k UTF8String]);
 for (id k in [[s allObjects] sortedArrayUsingSelector:@selector(compare:)]) printf("%s ", [k UTF8String]);
 NSMutableSet *m = [NSMutableSet set]; [m unionSet:s]; printf("%d %d\n", (int)m.count, [[s valueForKey:@"length"] isEqual:[NSSet setWithObject:@1]]);
 NSEnumerator *e = @[@1,@2].objectEnumerator; id x; int n = 0; while (x = [e nextObject]) n++; printf("%d %d\n", n, a != nil);
 NSDateFormatter *f = [NSDateFormatter new]; f.locale = [NSLocale localeWithLocaleIdentifier:@"en_US_POSIX"]; f.dateFormat = @"yyyy-MM-dd HH:mm Z"; printf("%.0f\n", [f dateFromString:@"2001-01-01 01:00 +0100"].timeIntervalSinceReferenceDate);
 NSString *no = nil; printf("%d\n", [no copy] == nil);
 } return 0; }
