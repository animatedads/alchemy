#import <Foundation/Foundation.h>
void say(id x) { printf("%s\n", [[x description] UTF8String]); }
int main() {
  @autoreleasepool {
    NSString *s = @"Hello, World";
    say([s uppercaseString]); say([s substringToIndex:5]); say([s substringWithRange:NSMakeRange(7, 3)]);
    NSRange r = [s rangeOfString:@"World"]; printf("%lu %lu\n", (unsigned long)r.location, (unsigned long)r.length);
    printf("%d %d\n", [s rangeOfString:@"zz"].location == NSNotFound, [s hasPrefix:@"Hell"]);
    say([[s componentsSeparatedByString:@", "] lastObject]);
    say([s stringByReplacingOccurrencesOfString:@"l" withString:@"L"]);
    say([@"  trim me \n" stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]]);
    NSMutableString *m = [NSMutableString stringWithString:@"abc"];
    [m appendString:@"def"]; [m insertString:@"--" atIndex:3]; [m appendFormat:@"%d", 7]; say(m);
    [m deleteCharactersInRange:NSMakeRange(0, 3)]; say(m);
    NSMutableArray *a = [NSMutableArray arrayWithObjects:@"b", @"a", @"c", nil];
    [a sortUsingSelector:@selector(compare:)]; say([a componentsJoinedByString:@"+"]);
    [a insertObject:@"z" atIndex:1]; [a removeObject:@"b"]; [a exchangeObjectAtIndex:0 withObjectAtIndex:2]; a[1] = @"Y"; say([a componentsJoinedByString:@"+"]);
    printf("%lu %d %d\n", (unsigned long)[a count], [a containsObject:@"a"], (int)[a indexOfObject:@"a"]);
    NSMutableDictionary *d = [@{@"one": @1, @"two": @2} mutableCopy];
    d[@"three"] = @3; [d removeObjectForKey:@"one"]; d[@"two"] = @22;
    printf("%lu %d %d\n", (unsigned long)d.count, [d[@"two"] intValue], d[@"none"] == nil);
    say([[[d allKeys] sortedArrayUsingSelector:@selector(compare:)] componentsJoinedByString:@","]);
    NSSet *t = [NSSet setWithObjects:@1, @2, @1, nil]; printf("%lu %d\n", (unsigned long)[t count], [t containsObject:@2]);
    printf("%d %d %d\n", [@[@1, @"x"] isEqual:@[@1, @"x"]], [@1 isEqual:@1.0], [@{@"a": @1} isEqualToDictionary:@{@"a": @1}]);
    printf("%d %d\n", (int)[@"a" compare:@"b"], (int)[@"B" caseInsensitiveCompare:@"a"]);
    NSError *e = [NSError errorWithDomain:@"D" code:7 userInfo:@{NSLocalizedDescriptionKey: @"bad day"}];
    printf("%s %ld\n", [[e localizedDescription] UTF8String], (long)[e code]);
    NSEnumerator *en = [@[@1, @2, @3] reverseObjectEnumerator]; id x; while ((x = [en nextObject])) printf("%d ", [x intValue]); printf("\n");
    NSString *nothing = nil; printf("%lu %d\n", (unsigned long)[nothing length], [nothing isEqualToString:@"a"]);
    say([NSString stringWithFormat:@"%@ %5.2f %-4d| %s %ld", @"s", 2.345, 7, "c", 9L]);
    say([@"hello big world" capitalizedString]);
  }
  return 0;
}
