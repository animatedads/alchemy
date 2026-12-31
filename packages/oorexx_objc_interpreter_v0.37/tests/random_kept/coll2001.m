#import <Foundation/Foundation.h>
static NSComparisonResult by(id a, id b) { return [a compare:b]; }
int main() {
  @autoreleasepool {
    NSMutableArray *a = [NSMutableArray array]; NSMutableDictionary *d = [NSMutableDictionary dictionary]; NSMutableString *s = [NSMutableString string]; NSMutableSet *t = [NSMutableSet set]; NSString *p = @"";
    @try { p = [s substringToIndex:9]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [p UTF8String]);
    @try { [a removeObject:@""]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%d %d %d\n", (int)[a indexOfObject:@""], [p intValue], (int)[p compare:@"Apple"]);
    @try { d[p] = @"Apple"; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%lu %d %d\n", (unsigned long)[t count], [t containsObject:[NSString stringWithFormat:@"%d-%@", -36, p]], [a containsObject:[[s copy] description]]);
    @try { if ([s length] < 60) [s appendFormat:@"%01d|%.0f", -25, 0.125]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [p UTF8String]);
    @try { [a addObject:[[s copy] lowercaseString]]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [s UTF8String]);
    @try { [d removeObjectForKey:@"a,b,c"]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [p UTF8String]);
    @try { d[[[s copy] description]] = @(6); } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [[a componentsJoinedByString:@"/"] UTF8String]);
    @try { [a insertObject:@"12" atIndex:2]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%d %d %d\n", (int)[a indexOfObject:@"12"], [p intValue], (int)[p compare:@"fig"]);
    @try { p = [a componentsJoinedByString:@","]; if ([p length] > 30) p = [p substringToIndex:20]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%d %d %d\n", (int)[a indexOfObject:[NSString stringWithFormat:@"%d-%@", -42, p]], [p intValue], (int)[p compare:@"Apple"]);
    @try { [a removeObject:@"Apple"]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    for (id k in [[d allKeys] sortedArrayUsingSelector:@selector(compare:)]) printf("%s=%s ", [k UTF8String], [[d[k] description] UTF8String]); printf("\n");
    @try { [s deleteCharactersInRange:NSMakeRange(0, 0)]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    for (id k in [[d allKeys] sortedArrayUsingSelector:@selector(compare:)]) printf("%s=%s ", [k UTF8String], [[d[k] description] UTF8String]); printf("\n");
    @try { d[@"kiwi"] = @(4); } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [p UTF8String]);
    @try { [a removeObject:@"kiwi"]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%.3f %d %d\n", [@"kiwi" doubleValue], [p hasPrefix:@"a"], [p hasSuffix:@"12"]);
    @try { [a insertObject:@"zz top" atIndex:1]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    for (id k in [[d allKeys] sortedArrayUsingSelector:@selector(compare:)]) printf("%s=%s ", [k UTF8String], [[d[k] description] UTF8String]); printf("\n");
    @try { [a addObject:@"12"]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%d %d %d\n", (int)[a indexOfObject:@"12"], [p intValue], (int)[p compare:[p uppercaseString]]);
    @try { [a removeObjectAtIndex:1]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [p UTF8String]);
    @try { [a exchangeObjectAtIndex:0 withObjectAtIndex:1]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    for (id k in [[d allKeys] sortedArrayUsingSelector:@selector(compare:)]) printf("%s=%s ", [k UTF8String], [[d[k] description] UTF8String]); printf("\n");
    @try { [a sortUsingSelector:@selector(compare:)]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%.3f %d %d\n", [[[s copy] lowercaseString] doubleValue], [p hasPrefix:@"a"], [p hasSuffix:@"pear 7"]);
    @try { [a insertObject:@"12" atIndex:1]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [[a componentsJoinedByString:@"/"] UTF8String]);
    @try { d[@"Apple"] = p; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [s UTF8String]);
    @try { if ([s length] < 60) [s appendString:p]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    for (id k in [[d allKeys] sortedArrayUsingSelector:@selector(compare:)]) printf("%s=%s ", [k UTF8String], [[d[k] description] UTF8String]); printf("\n");
    @try { d[[[s copy] description]] = @(6); } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%d %d %d\n", (int)[a indexOfObject:[[s copy] description]], [p intValue], (int)[p compare:p]);
    @try { p = [a componentsJoinedByString:@","]; if ([p length] > 30) p = [p substringToIndex:20]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [p UTF8String]);
    @try { d[[NSString stringWithFormat:@"%d-%@", 31, p]] = @(8); } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [p UTF8String]);
    @try { [d removeObjectForKey:@"zz top"]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    for (id k in [[d allKeys] sortedArrayUsingSelector:@selector(compare:)]) printf("%s=%s ", [k UTF8String], [[d[k] description] UTF8String]); printf("\n");
    @try { a[3] = @""; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%d %d %d\n", (int)[a indexOfObject:@""], [p intValue], (int)[p compare:p]);
    @try { [a sortUsingSelector:@selector(compare:)]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [s UTF8String]);
    @try { p = [a componentsJoinedByString:@","]; if ([p length] > 30) p = [p substringToIndex:20]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%.3f %d %d\n", [[[s copy] description] doubleValue], [p hasPrefix:@"a"], [p hasSuffix:@"zz top"]);
    @try { p = [[[[s copy] description] componentsSeparatedByString:@"--"] lastObject]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    for (id k in [[d allKeys] sortedArrayUsingSelector:@selector(compare:)]) printf("%s=%s ", [k UTF8String], [[d[k] description] UTF8String]); printf("\n");
    @try { [a removeObject:@""]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    { NSRange r = [s rangeOfString:@"12"]; if (r.location == NSNotFound) printf("none\n"); else printf("%lu+%lu\n", (unsigned long)r.location, (unsigned long)r.length); }
  }
  return 0;
}
