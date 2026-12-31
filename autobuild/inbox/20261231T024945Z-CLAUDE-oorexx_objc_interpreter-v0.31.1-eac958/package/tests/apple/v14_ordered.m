#import <Foundation/Foundation.h>
static void show(NSString *w, id o) { printf("%s: %s\n", w.UTF8String, [[o isKindOfClass:[NSOrderedSet class]] ? [o array] : o componentsJoinedByString:@" "].UTF8String); }
int main(void) { @autoreleasepool {
  NSOrderedSet *a = [NSOrderedSet orderedSetWithObjects:@"d", @"a", @"c", @"a", @"b", nil]; show(@"a", a); show(@"rev", a.reversedOrderedSet);
  show(@"sorted", [a sortedArrayUsingComparator:^NSComparisonResult(id x, id y) { return [x compare:y]; }]);
  show(@"desc", [a sortedArrayUsingDescriptors:@[[NSSortDescriptor sortDescriptorWithKey:@"self" ascending:NO]]]);
  show(@"filter", [a filteredOrderedSetUsingPredicate:[NSPredicate predicateWithFormat:@"SELF > 'a'"]]); show(@"len", [a valueForKey:@"length"]); show(@"up", [a valueForKey:@"uppercaseString"]);
  NSMutableOrderedSet *m = [a mutableCopy]; [m exchangeObjectAtIndex:0 withObjectAtIndex:3]; show(@"exch", m); m[1] = @"z"; show(@"set", m); [m setObject:@"q" atIndex:4]; show(@"end", m);
  [m moveObjectsAtIndexes:[NSIndexSet indexSetWithIndexesInRange:NSMakeRange(0, 2)] toIndex:2]; show(@"move", m); [m removeObjectsInArray:@[@"q", @"zz"]]; show(@"rem", m);
  [m unionOrderedSet:a]; show(@"union", m); [m minusSet:[NSSet setWithObjects:@"z", @"d", nil]]; show(@"minus", m); [m intersectSet:[NSSet setWithObjects:@"a", @"b", nil]]; show(@"inter", m);
  printf("%d %d %d\n", [m isSubsetOfOrderedSet:a], [a isSubsetOfSet:[NSSet setWithObject:@"a"]], [a intersectsSet:[NSSet setWithObject:@"a"]]);
  [m sortUsingComparator:^NSComparisonResult(id x, id y) { return [x compare:y]; }]; show(@"sort", m); [m insertObjects:@[@"1", @"2"] atIndexes:[NSIndexSet indexSetWithIndexesInRange:NSMakeRange(1, 2)]]; show(@"ins", m); [m removeObjectsInRange:NSMakeRange(0, 2)]; show(@"range", m);
  for (NSString *s in m.reverseObjectEnumerator) printf("%s ", s.UTF8String); printf("%lu\n", (unsigned long)[a indexOfObjectPassingTest:^BOOL(id o, NSUInteger i, BOOL *stop) { return [o isEqual:@"c"]; }]);
  [m filterUsingPredicate:[NSPredicate predicateWithFormat:@"SELF == 'b'"]]; show(@"left", m); show(@"copy", [m copy]);
  @try { for (id x in m) [m addObject:@"new"]; } @catch (NSException *e) { printf("%s\n", e.name.UTF8String); }
} return 0; }
