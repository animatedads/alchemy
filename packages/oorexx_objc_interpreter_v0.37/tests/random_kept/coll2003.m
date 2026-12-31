#import <Foundation/Foundation.h>
static NSComparisonResult by(id a, id b) { return [a compare:b]; }
int main() {
  @autoreleasepool {
    NSMutableArray *a = [NSMutableArray array]; NSMutableDictionary *d = [NSMutableDictionary dictionary]; NSMutableString *s = [NSMutableString string]; NSMutableSet *t = [NSMutableSet set]; NSString *p = @"";
    @try { p = [a componentsJoinedByString:@","]; if ([p length] > 30) p = [p substringToIndex:20]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%.3f %d %d\n", [[[s copy] description] doubleValue], [p hasPrefix:@"a"], [p hasSuffix:@"zz top"]);
    @try { [t addObject:[p uppercaseString]]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [p UTF8String]);
    @try { [t removeObject:@""]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%d %d %d\n", (int)[a indexOfObject:@""], [p intValue], (int)[p compare:@"pear 7"]);
    @try { p = [s substringToIndex:8]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%lu %d %d\n", (unsigned long)[t count], [t containsObject:[[s copy] lowercaseString]], [a containsObject:@"12"]);
    @try { [t removeObject:@"pear 7"]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%lu %d %d\n", (unsigned long)[t count], [t containsObject:[[s copy] description]], [a containsObject:@"12"]);
    @try { p = [[@"zz top" componentsSeparatedByString:@"a"] lastObject]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    { NSRange r = [s rangeOfString:@"fig"]; if (r.location == NSNotFound) printf("none\n"); else printf("%lu+%lu\n", (unsigned long)r.location, (unsigned long)r.length); }
    @try { p = [[@"pear 7" componentsSeparatedByString:@"a"] lastObject]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%.3f %d %d\n", [@"pear 7" doubleValue], [p hasPrefix:@"a"], [p hasSuffix:@"12"]);
    @try { [t addObject:@"fig"]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [p UTF8String]);
    @try { d[@""] = [[s copy] description]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    { NSRange r = [s rangeOfString:@"12"]; if (r.location == NSNotFound) printf("none\n"); else printf("%lu+%lu\n", (unsigned long)r.location, (unsigned long)r.length); }
    @try { if ([s length] < 60) [s appendFormat:@"%05d|%.0f", -36, 9.99]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [[a componentsJoinedByString:@"/"] UTF8String]);
    @try { [t addObject:[[s copy] lowercaseString]]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%d %d %d\n", (int)[a indexOfObject:[[s copy] lowercaseString]], [p intValue], (int)[p compare:[p uppercaseString]]);
    @try { a[4] = [p uppercaseString]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [p UTF8String]);
    @try { [a insertObject:[[s copy] lowercaseString] atIndex:3]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    { NSRange r = [s rangeOfString:@"12"]; if (r.location == NSNotFound) printf("none\n"); else printf("%lu+%lu\n", (unsigned long)r.location, (unsigned long)r.length); }
    @try { if ([s length] < 60) [s appendFormat:@"%04d|%.0f", 14, 9.99]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%.3f %d %d\n", [@"zz top" doubleValue], [p hasPrefix:@"a"], [p hasSuffix:@"a,b,c"]);
    @try { [s insertString:@"pear 7" atIndex:9]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    for (id k in [[d allKeys] sortedArrayUsingSelector:@selector(compare:)]) printf("%s=%s ", [k UTF8String], [[d[k] description] UTF8String]); printf("\n");
    @try { [a addObject:p]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [[a componentsJoinedByString:@"/"] UTF8String]);
    @try { p = [@"a,b,c" substringFromIndex:1]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%.3f %d %d\n", [@"a,b,c" doubleValue], [p hasPrefix:@"a"], [p hasSuffix:@"kiwi"]);
    @try { p = [[NSString stringWithFormat:@"%d-%@", -39, p] substringFromIndex:2]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    { NSRange r = [s rangeOfString:@"pear 7"]; if (r.location == NSNotFound) printf("none\n"); else printf("%lu+%lu\n", (unsigned long)r.location, (unsigned long)r.length); }
    @try { p = [@"kiwi" substringFromIndex:0]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [p UTF8String]);
    @try { [t addObject:@"zz top"]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [p UTF8String]);
    @try { [a exchangeObjectAtIndex:0 withObjectAtIndex:0]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [[a componentsJoinedByString:@"/"] UTF8String]);
    @try { [d removeObjectForKey:@""]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [[a componentsJoinedByString:@"/"] UTF8String]);
    @try { if ([s length] < 60) [s appendFormat:@"%04d|%.0f", 99, 0.125]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%.3f %d %d\n", [@"zz top" doubleValue], [p hasPrefix:@"a"], [p hasSuffix:@"12"]);
    @try { p = [a componentsJoinedByString:@","]; if ([p length] > 30) p = [p substringToIndex:20]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [s UTF8String]);
    @try { [t addObject:@"Apple"]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [p UTF8String]);
    @try { [d removeObjectForKey:@"12"]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [p UTF8String]);
    @try { [s deleteCharactersInRange:NSMakeRange(1, 3)]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [[a componentsJoinedByString:@"/"] UTF8String]);
    @try { [a removeObject:[[s copy] lowercaseString]]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [[a componentsJoinedByString:@"/"] UTF8String]);
    @try { if ([s length] < 60) [s appendString:[[s copy] lowercaseString]]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    { NSRange r = [s rangeOfString:@"a,b,c"]; if (r.location == NSNotFound) printf("none\n"); else printf("%lu+%lu\n", (unsigned long)r.location, (unsigned long)r.length); }
    @try { p = [[[s copy] lowercaseString] substringFromIndex:2]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [p UTF8String]);
  }
  return 0;
}
