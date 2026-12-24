#import <Foundation/Foundation.h>
static NSComparisonResult by(id a, id b) { return [a compare:b]; }
int main() {
  @autoreleasepool {
    NSMutableArray *a = [NSMutableArray array]; NSMutableDictionary *d = [NSMutableDictionary dictionary]; NSMutableString *s = [NSMutableString string]; NSMutableSet *t = [NSMutableSet set]; NSString *p = @"";
    @try { p = [[[[s copy] lowercaseString] componentsSeparatedByString:@"a"] lastObject]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [s UTF8String]);
    @try { [a addObject:@"a,b,c"]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [[a componentsJoinedByString:@"/"] UTF8String]);
    @try { [a exchangeObjectAtIndex:0 withObjectAtIndex:2]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%lu %d %d\n", (unsigned long)[t count], [t containsObject:@"zz top"], [a containsObject:p]);
    @try { [s deleteCharactersInRange:NSMakeRange(0, 2)]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [[a componentsJoinedByString:@"/"] UTF8String]);
    @try { p = [[[p uppercaseString] componentsSeparatedByString:@","] lastObject]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [s UTF8String]);
    @try { if ([s length] < 60) [s appendFormat:@"%02d|%.2f", 42, 0.125]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%d %d %d\n", (int)[a indexOfObject:p], [p intValue], (int)[p compare:@"kiwi"]);
    @try { if ([s length] < 60) [s appendString:@"fig"]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%d %d %d\n", (int)[a indexOfObject:@"fig"], [p intValue], (int)[p compare:@"zz top"]);
    @try { [d removeObjectForKey:@"kiwi"]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [[a componentsJoinedByString:@"/"] UTF8String]);
    @try { p = [a componentsJoinedByString:@","]; if ([p length] > 30) p = [p substringToIndex:20]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%d %d %d\n", (int)[a indexOfObject:@"a,b,c"], [p intValue], (int)[p compare:@""]);
    @try { [s deleteCharactersInRange:NSMakeRange(1, 2)]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%.3f %d %d\n", [[[s copy] lowercaseString] doubleValue], [p hasPrefix:@"a"], [p hasSuffix:@"12"]);
    @try { p = [@"" stringByReplacingOccurrencesOfString:@"p" withString:@"XY"]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [[a componentsJoinedByString:@"/"] UTF8String]);
    @try { d[[NSString stringWithFormat:@"%d-%@", -30, p]] = @(1); } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [p UTF8String]);
    @try { [a removeObjectAtIndex:3]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%.3f %d %d\n", [[[s copy] description] doubleValue], [p hasPrefix:@"a"], [p hasSuffix:@"fig"]);
    @try { [a addObject:[[s copy] description]]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%.3f %d %d\n", [[[s copy] description] doubleValue], [p hasPrefix:@"a"], [p hasSuffix:@"12"]);
    @try { [a removeObjectAtIndex:4]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%lu %d %d\n", (unsigned long)[t count], [t containsObject:@"fig"], [a containsObject:@"fig"]);
    @try { [a exchangeObjectAtIndex:0 withObjectAtIndex:1]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [s UTF8String]);
    @try { if ([s length] < 60) [s appendFormat:@"%02d|%.1f", 21, 9.99]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    { NSRange r = [s rangeOfString:@"a,b,c"]; if (r.location == NSNotFound) printf("none\n"); else printf("%lu+%lu\n", (unsigned long)r.location, (unsigned long)r.length); }
    @try { [s deleteCharactersInRange:NSMakeRange(1, 0)]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    { NSRange r = [s rangeOfString:@"zz top"]; if (r.location == NSNotFound) printf("none\n"); else printf("%lu+%lu\n", (unsigned long)r.location, (unsigned long)r.length); }
    @try { d[@"kiwi"] = @"a,b,c"; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [s UTF8String]);
    @try { [a removeObjectAtIndex:0]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    { NSRange r = [s rangeOfString:@"Apple"]; if (r.location == NSNotFound) printf("none\n"); else printf("%lu+%lu\n", (unsigned long)r.location, (unsigned long)r.length); }
    @try { [t removeObject:@"a,b,c"]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%.3f %d %d\n", [@"a,b,c" doubleValue], [p hasPrefix:@"a"], [p hasSuffix:@"kiwi"]);
    @try { [t removeObject:@""]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%.3f %d %d\n", [@"" doubleValue], [p hasPrefix:@"a"], [p hasSuffix:@"kiwi"]);
    @try { p = [[[[s copy] lowercaseString] componentsSeparatedByString:@"--"] lastObject]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%lu %d %d\n", (unsigned long)[t count], [t containsObject:@"pear 7"], [a containsObject:[[s copy] lowercaseString]]);
    @try { [a removeObjectAtIndex:2]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    { NSRange r = [s rangeOfString:@"fig"]; if (r.location == NSNotFound) printf("none\n"); else printf("%lu+%lu\n", (unsigned long)r.location, (unsigned long)r.length); }
    @try { p = [@"" substringFromIndex:2]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%lu %d %d\n", (unsigned long)[t count], [t containsObject:@"zz top"], [a containsObject:[NSString stringWithFormat:@"%d-%@", 47, p]]);
    @try { [d removeObjectForKey:[[s copy] lowercaseString]]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    for (id k in [[d allKeys] sortedArrayUsingSelector:@selector(compare:)]) printf("%s=%s ", [k UTF8String], [[d[k] description] UTF8String]); printf("\n");
    @try { [s insertString:@"kiwi" atIndex:2]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%.3f %d %d\n", [@"kiwi" doubleValue], [p hasPrefix:@"a"], [p hasSuffix:@"Apple"]);
    @try { [s insertString:[NSString stringWithFormat:@"%d-%@", 43, p] atIndex:1]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    { NSRange r = [s rangeOfString:@"a,b,c"]; if (r.location == NSNotFound) printf("none\n"); else printf("%lu+%lu\n", (unsigned long)r.location, (unsigned long)r.length); }
    @try { if ([s length] < 60) [s appendFormat:@"%01d|%.1f", -99, 0.125]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    { NSRange r = [s rangeOfString:@"pear 7"]; if (r.location == NSNotFound) printf("none\n"); else printf("%lu+%lu\n", (unsigned long)r.location, (unsigned long)r.length); }
    @try { d[[NSString stringWithFormat:@"%d-%@", -28, p]] = @(3); } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [[a componentsJoinedByString:@"/"] UTF8String]);
  }
  return 0;
}
