#import <Foundation/Foundation.h>
static NSComparisonResult by(id a, id b) { return [a compare:b]; }
int main() {
  @autoreleasepool {
    NSMutableArray *a = [NSMutableArray array]; NSMutableDictionary *d = [NSMutableDictionary dictionary]; NSMutableString *s = [NSMutableString string]; NSMutableSet *t = [NSMutableSet set]; NSString *p = @"";
    @try { [a insertObject:@"12" atIndex:3]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [[a componentsJoinedByString:@"/"] UTF8String]);
    @try { [a addObject:@"a,b,c"]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    { NSRange r = [s rangeOfString:@"zz top"]; if (r.location == NSNotFound) printf("none\n"); else printf("%lu+%lu\n", (unsigned long)r.location, (unsigned long)r.length); }
    @try { [d removeObjectForKey:[[s copy] lowercaseString]]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    { NSRange r = [s rangeOfString:@"12"]; if (r.location == NSNotFound) printf("none\n"); else printf("%lu+%lu\n", (unsigned long)r.location, (unsigned long)r.length); }
    @try { if ([s length] < 60) [s appendFormat:@"%04d|%.3f", 56, 1.0]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%.3f %d %d\n", [@"" doubleValue], [p hasPrefix:@"a"], [p hasSuffix:@"a,b,c"]);
    @try { [s insertString:@"12" atIndex:2]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%d %d %d\n", (int)[a indexOfObject:@"12"], [p intValue], (int)[p compare:@"Apple"]);
    @try { if ([s length] < 60) [s appendFormat:@"%04d|%.0f", -56, 2.25]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [[a componentsJoinedByString:@"/"] UTF8String]);
    @try { [a exchangeObjectAtIndex:0 withObjectAtIndex:1]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [s UTF8String]);
    @try { [d removeObjectForKey:@""]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    { NSRange r = [s rangeOfString:@"a,b,c"]; if (r.location == NSNotFound) printf("none\n"); else printf("%lu+%lu\n", (unsigned long)r.location, (unsigned long)r.length); }
    @try { [t removeObject:[[s copy] description]]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    { NSRange r = [s rangeOfString:@"pear 7"]; if (r.location == NSNotFound) printf("none\n"); else printf("%lu+%lu\n", (unsigned long)r.location, (unsigned long)r.length); }
    @try { [s insertString:@"zz top" atIndex:7]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%d %d %d\n", (int)[a indexOfObject:@"zz top"], [p intValue], (int)[p compare:[[s copy] lowercaseString]]);
    @try { [d removeObjectForKey:@"fig"]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%d %d %d\n", (int)[a indexOfObject:@"fig"], [p intValue], (int)[p compare:@"zz top"]);
    @try { p = [@"Apple" stringByReplacingOccurrencesOfString:@"p" withString:@"XY"]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    { NSRange r = [s rangeOfString:@"zz top"]; if (r.location == NSNotFound) printf("none\n"); else printf("%lu+%lu\n", (unsigned long)r.location, (unsigned long)r.length); }
    @try { [s insertString:@"zz top" atIndex:1]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    { NSRange r = [s rangeOfString:@"a,b,c"]; if (r.location == NSNotFound) printf("none\n"); else printf("%lu+%lu\n", (unsigned long)r.location, (unsigned long)r.length); }
    @try { p = [[NSString stringWithFormat:@"%d-%@", 8, p] stringByReplacingOccurrencesOfString:@"a" withString:@""]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%.3f %d %d\n", [[NSString stringWithFormat:@"%d-%@", 8, p] doubleValue], [p hasPrefix:@"a"], [p hasSuffix:@"pear 7"]);
    @try { p = [s substringToIndex:2]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    for (id k in [[d allKeys] sortedArrayUsingSelector:@selector(compare:)]) printf("%s=%s ", [k UTF8String], [[d[k] description] UTF8String]); printf("\n");
    @try { a[0] = @""; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%d %d %d\n", (int)[a indexOfObject:@""], [p intValue], (int)[p compare:@"kiwi"]);
    @try { p = [a componentsJoinedByString:@","]; if ([p length] > 30) p = [p substringToIndex:20]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%d %d %d\n", (int)[a indexOfObject:@"Apple"], [p intValue], (int)[p compare:[[s copy] lowercaseString]]);
    @try { [s deleteCharactersInRange:NSMakeRange(1, 2)]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    for (id k in [[d allKeys] sortedArrayUsingSelector:@selector(compare:)]) printf("%s=%s ", [k UTF8String], [[d[k] description] UTF8String]); printf("\n");
    @try { [a addObject:[NSString stringWithFormat:@"%d-%@", -27, p]]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%d %d %d\n", (int)[a indexOfObject:[NSString stringWithFormat:@"%d-%@", -27, p]], [p intValue], (int)[p compare:[p uppercaseString]]);
    @try { [a removeObjectAtIndex:3]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [s UTF8String]);
    @try { if ([s length] < 60) [s appendFormat:@"%02d|%.1f", 52, 0.125]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    for (id k in [[d allKeys] sortedArrayUsingSelector:@selector(compare:)]) printf("%s=%s ", [k UTF8String], [[d[k] description] UTF8String]); printf("\n");
    @try { [a insertObject:[NSString stringWithFormat:@"%d-%@", -16, p] atIndex:0]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [[a componentsJoinedByString:@"/"] UTF8String]);
    @try { d[p] = @(9); } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [[a componentsJoinedByString:@"/"] UTF8String]);
    @try { a[0] = @"kiwi"; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%d %d %d\n", (int)[a indexOfObject:@"kiwi"], [p intValue], (int)[p compare:[NSString stringWithFormat:@"%d-%@", 7, p]]);
    @try { [s insertString:@"fig" atIndex:2]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [[a componentsJoinedByString:@"/"] UTF8String]);
    @try { p = [[@"fig" componentsSeparatedByString:@"--"] lastObject]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%lu %d %d\n", (unsigned long)[t count], [t containsObject:@"kiwi"], [a containsObject:@"kiwi"]);
    @try { [d removeObjectForKey:p]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%d %d %d\n", (int)[a indexOfObject:p], [p intValue], (int)[p compare:@"Apple"]);
    @try { d[[[s copy] lowercaseString]] = @(0); } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [p UTF8String]);
    @try { [a sortUsingSelector:@selector(compare:)]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    for (id k in [[d allKeys] sortedArrayUsingSelector:@selector(compare:)]) printf("%s=%s ", [k UTF8String], [[d[k] description] UTF8String]); printf("\n");
    @try { d[@"zz top"] = @(3); } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%lu %d %d\n", (unsigned long)[t count], [t containsObject:@"pear 7"], [a containsObject:@""]);
  }
  return 0;
}
