#import <Foundation/Foundation.h>
static NSComparisonResult by(id a, id b) { return [a compare:b]; }
int main() {
  @autoreleasepool {
    NSMutableArray *a = [NSMutableArray array]; NSMutableDictionary *d = [NSMutableDictionary dictionary]; NSMutableString *s = [NSMutableString string]; NSMutableSet *t = [NSMutableSet set]; NSString *p = @"";
    @try { [a removeObjectAtIndex:3]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%.3f %d %d\n", [@"kiwi" doubleValue], [p hasPrefix:@"a"], [p hasSuffix:@"fig"]);
    @try { p = [@"a,b,c" stringByReplacingOccurrencesOfString:@"p" withString:@""]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [[a componentsJoinedByString:@"/"] UTF8String]);
    @try { [t addObject:p]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [s UTF8String]);
    @try { d[@"pear 7"] = @(4); } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%lu %d %d\n", (unsigned long)[t count], [t containsObject:@"a,b,c"], [a containsObject:@"fig"]);
    @try { p = [@"fig" substringFromIndex:2]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    for (id k in [[d allKeys] sortedArrayUsingSelector:@selector(compare:)]) printf("%s=%s ", [k UTF8String], [[d[k] description] UTF8String]); printf("\n");
    @try { d[@""] = @(8); } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%d %d %d\n", (int)[a indexOfObject:@""], [p intValue], (int)[p compare:@"kiwi"]);
    @try { [a exchangeObjectAtIndex:0 withObjectAtIndex:2]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%d %d %d\n", (int)[a indexOfObject:@"pear 7"], [p intValue], (int)[p compare:@"fig"]);
    @try { [t addObject:@"pear 7"]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [p UTF8String]);
    @try { if ([s length] < 60) [s appendString:@"pear 7"]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [p UTF8String]);
    @try { [a exchangeObjectAtIndex:0 withObjectAtIndex:0]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%d %d %d\n", (int)[a indexOfObject:@"a,b,c"], [p intValue], (int)[p compare:[NSString stringWithFormat:@"%d-%@", -16, p]]);
    @try { if ([s length] < 60) [s appendString:@"a,b,c"]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%.3f %d %d\n", [@"a,b,c" doubleValue], [p hasPrefix:@"a"], [p hasSuffix:@"Apple"]);
    @try { [t removeObject:@"a,b,c"]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%lu %d %d\n", (unsigned long)[t count], [t containsObject:[NSString stringWithFormat:@"%d-%@", 2, p]], [a containsObject:@"a,b,c"]);
    @try { [a sortUsingSelector:@selector(compare:)]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    for (id k in [[d allKeys] sortedArrayUsingSelector:@selector(compare:)]) printf("%s=%s ", [k UTF8String], [[d[k] description] UTF8String]); printf("\n");
    @try { [a sortUsingSelector:@selector(compare:)]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    { NSRange r = [s rangeOfString:@"zz top"]; if (r.location == NSNotFound) printf("none\n"); else printf("%lu+%lu\n", (unsigned long)r.location, (unsigned long)r.length); }
    @try { [a addObject:@""]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [[a componentsJoinedByString:@"/"] UTF8String]);
    @try { p = [a componentsJoinedByString:@","]; if ([p length] > 30) p = [p substringToIndex:20]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [[a componentsJoinedByString:@"/"] UTF8String]);
    @try { [t addObject:@"12"]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [[a componentsJoinedByString:@"/"] UTF8String]);
    @try { [a removeObjectAtIndex:2]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [s UTF8String]);
    @try { d[@"12"] = @(2); } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [p UTF8String]);
    @try { [a sortUsingSelector:@selector(compare:)]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%lu %d %d\n", (unsigned long)[t count], [t containsObject:[NSString stringWithFormat:@"%d-%@", 31, p]], [a containsObject:@"fig"]);
    @try { [a sortUsingSelector:@selector(compare:)]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [p UTF8String]);
    @try { [d removeObjectForKey:@"fig"]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%lu %d %d\n", (unsigned long)[t count], [t containsObject:@"Apple"], [a containsObject:@"Apple"]);
    @try { p = [s substringToIndex:7]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    { NSRange r = [s rangeOfString:@"pear 7"]; if (r.location == NSNotFound) printf("none\n"); else printf("%lu+%lu\n", (unsigned long)r.location, (unsigned long)r.length); }
    @try { [a removeObject:[NSString stringWithFormat:@"%d-%@", 18, p]]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [p UTF8String]);
    @try { [a removeObjectAtIndex:4]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%d %d %d\n", (int)[a indexOfObject:@"Apple"], [p intValue], (int)[p compare:@""]);
    @try { [t removeObject:@"Apple"]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [s UTF8String]);
    @try { [d removeObjectForKey:@"zz top"]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [p UTF8String]);
    @try { d[@"Apple"] = @(6); } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    for (id k in [[d allKeys] sortedArrayUsingSelector:@selector(compare:)]) printf("%s=%s ", [k UTF8String], [[d[k] description] UTF8String]); printf("\n");
    @try { p = [@"12" substringFromIndex:0]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%d %d %d\n", (int)[a indexOfObject:@"12"], [p intValue], (int)[p compare:[p uppercaseString]]);
    @try { [a addObject:[NSString stringWithFormat:@"%d-%@", -43, p]]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [p UTF8String]);
  }
  return 0;
}
