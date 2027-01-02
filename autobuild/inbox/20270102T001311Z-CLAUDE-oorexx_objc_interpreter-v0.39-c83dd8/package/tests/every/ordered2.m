#import <Foundation/Foundation.h>
int main() { @autoreleasepool { NSOrderedSet *a = [NSOrderedSet orderedSetWithObjects:@"a", @"b", nil], *b = [NSOrderedSet orderedSetWithArray:@[@"a", @"b", @"a"]], *c = [NSOrderedSet orderedSetWithObjects:@"b", @"a", nil];
  printf("%d %d %d %d\n", [a isEqual:b], [a isEqualToOrderedSet:c], [a isEqual:@[@"a", @"b"]], [@[a] isEqual:@[b]]);
  NSMutableOrderedSet *m = [NSMutableOrderedSet orderedSetWithArray:@[@"a", @"b"]]; @try { [m insertObject:@"a" atIndex:4]; } @catch (NSException *e) { printf("%s\n", e.name.UTF8String); } [m insertObject:@"a" atIndex:2]; printf("%d\n", [m isEqual:a]);
  printf("%d %d\n", [[NSTimeZone timeZoneForSecondsFromGMT:60] isEqual:[NSTimeZone timeZoneForSecondsFromGMT:60]], [[NSIndexSet indexSetWithIndex:2] isEqual:[NSIndexSet indexSetWithIndex:2]]);
  } return 0; }
