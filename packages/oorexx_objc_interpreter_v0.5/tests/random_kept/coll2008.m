#import <Foundation/Foundation.h>
static NSComparisonResult by(id a, id b) { return [a compare:b]; }
int main() {
  @autoreleasepool {
    NSMutableArray *a = [NSMutableArray array]; NSMutableDictionary *d = [NSMutableDictionary dictionary]; NSMutableString *s = [NSMutableString string]; NSMutableSet *t = [NSMutableSet set]; NSString *p = @"";
    @try { [t addObject:@"zz top"]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [s UTF8String]);
    @try { if ([s length] < 60) [s appendString:[p uppercaseString]]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [s UTF8String]);
    @try { p = [[[NSString stringWithFormat:@"%d-%@", -43, p] componentsSeparatedByString:@"--"] lastObject]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [s UTF8String]);
    @try { [a removeObject:@""]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [s UTF8String]);
    @try { [a sortUsingSelector:@selector(compare:)]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%lu %d %d\n", (unsigned long)[t count], [t containsObject:@"kiwi"], [a containsObject:@"Apple"]);
    @try { p = [s substringToIndex:8]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%.3f %d %d\n", [@"a,b,c" doubleValue], [p hasPrefix:@"a"], [p hasSuffix:@"zz top"]);
    @try { [s insertString:@"zz top" atIndex:1]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%lu %d %d\n", (unsigned long)[t count], [t containsObject:[[s copy] lowercaseString]], [a containsObject:@"Apple"]);
    @try { [a insertObject:@"" atIndex:0]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%.3f %d %d\n", [@"" doubleValue], [p hasPrefix:@"a"], [p hasSuffix:@"Apple"]);
    @try { p = [@"12" substringFromIndex:0]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%.3f %d %d\n", [@"12" doubleValue], [p hasPrefix:@"a"], [p hasSuffix:@"zz top"]);
    @try { [a addObject:p]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [s UTF8String]);
    @try { [a addObject:@"fig"]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    { NSRange r = [s rangeOfString:@"12"]; if (r.location == NSNotFound) printf("none\n"); else printf("%lu+%lu\n", (unsigned long)r.location, (unsigned long)r.length); }
    @try { [a exchangeObjectAtIndex:0 withObjectAtIndex:2]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [p UTF8String]);
    @try { p = [[NSString stringWithFormat:@"%d-%@", 11, p] stringByReplacingOccurrencesOfString:@"1" withString:@"XY"]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%d %d %d\n", (int)[a indexOfObject:[NSString stringWithFormat:@"%d-%@", 11, p]], [p intValue], (int)[p compare:@"fig"]);
    @try { if ([s length] < 60) [s appendFormat:@"%01d|%.1f", 98, 0.125]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%d %d %d\n", (int)[a indexOfObject:[NSString stringWithFormat:@"%d-%@", -39, p]], [p intValue], (int)[p compare:[p uppercaseString]]);
    @try { [a addObject:[NSString stringWithFormat:@"%d-%@", -13, p]]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    { NSRange r = [s rangeOfString:@"12"]; if (r.location == NSNotFound) printf("none\n"); else printf("%lu+%lu\n", (unsigned long)r.location, (unsigned long)r.length); }
    @try { [a sortUsingSelector:@selector(compare:)]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%lu %d %d\n", (unsigned long)[t count], [t containsObject:[p uppercaseString]], [a containsObject:[[s copy] description]]);
    @try { [s insertString:@"Apple" atIndex:2]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [s UTF8String]);
    @try { p = [@"" stringByReplacingOccurrencesOfString:@"1" withString:@""]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%lu %d %d\n", (unsigned long)[t count], [t containsObject:@""], [a containsObject:@"12"]);
    @try { [s insertString:[[s copy] lowercaseString] atIndex:6]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [s UTF8String]);
    @try { [a insertObject:[p uppercaseString] atIndex:0]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [s UTF8String]);
    @try { [a removeObject:p]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%.3f %d %d\n", [p doubleValue], [p hasPrefix:@"a"], [p hasSuffix:@"a,b,c"]);
    @try { p = [@"fig" stringByReplacingOccurrencesOfString:@"1" withString:@"XY"]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%d %d %d\n", (int)[a indexOfObject:@"fig"], [p intValue], (int)[p compare:@"Apple"]);
    @try { if ([s length] < 60) [s appendFormat:@"%05d|%.0f", 67, 0.5]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%d %d %d\n", (int)[a indexOfObject:[[s copy] description]], [p intValue], (int)[p compare:[p uppercaseString]]);
    @try { [a removeObjectAtIndex:4]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%d %d %d\n", (int)[a indexOfObject:p], [p intValue], (int)[p compare:@"fig"]);
    @try { if ([s length] < 60) [s appendString:@"Apple"]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    { NSRange r = [s rangeOfString:@"Apple"]; if (r.location == NSNotFound) printf("none\n"); else printf("%lu+%lu\n", (unsigned long)r.location, (unsigned long)r.length); }
    @try { [a exchangeObjectAtIndex:0 withObjectAtIndex:0]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%d %d %d\n", (int)[a indexOfObject:p], [p intValue], (int)[p compare:[[s copy] lowercaseString]]);
    @try { [s deleteCharactersInRange:NSMakeRange(0, 1)]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    for (id k in [[d allKeys] sortedArrayUsingSelector:@selector(compare:)]) printf("%s=%s ", [k UTF8String], [[d[k] description] UTF8String]); printf("\n");
    @try { if ([s length] < 60) [s appendString:@"Apple"]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%lu %d %d\n", (unsigned long)[t count], [t containsObject:p], [a containsObject:[p uppercaseString]]);
    @try { [a addObject:@"pear 7"]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [p UTF8String]);
    @try { [t addObject:@"zz top"]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    for (id k in [[d allKeys] sortedArrayUsingSelector:@selector(compare:)]) printf("%s=%s ", [k UTF8String], [[d[k] description] UTF8String]); printf("\n");
  }
  return 0;
}
