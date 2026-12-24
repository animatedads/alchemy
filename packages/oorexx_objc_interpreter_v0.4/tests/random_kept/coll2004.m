#import <Foundation/Foundation.h>
static NSComparisonResult by(id a, id b) { return [a compare:b]; }
int main() {
  @autoreleasepool {
    NSMutableArray *a = [NSMutableArray array]; NSMutableDictionary *d = [NSMutableDictionary dictionary]; NSMutableString *s = [NSMutableString string]; NSMutableSet *t = [NSMutableSet set]; NSString *p = @"";
    @try { p = [[[s copy] lowercaseString] stringByReplacingOccurrencesOfString:@"p" withString:@""]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%d %d %d\n", (int)[a indexOfObject:[[s copy] lowercaseString]], [p intValue], (int)[p compare:[[s copy] lowercaseString]]);
    @try { [a removeObjectAtIndex:1]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    { NSRange r = [s rangeOfString:@"kiwi"]; if (r.location == NSNotFound) printf("none\n"); else printf("%lu+%lu\n", (unsigned long)r.location, (unsigned long)r.length); }
    @try { p = [[[[s copy] description] componentsSeparatedByString:@","] lastObject]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [p UTF8String]);
    @try { [a removeObject:@"a,b,c"]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%.3f %d %d\n", [@"a,b,c" doubleValue], [p hasPrefix:@"a"], [p hasSuffix:@"Apple"]);
    @try { if ([s length] < 60) [s appendString:@"12"]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%d %d %d\n", (int)[a indexOfObject:@"12"], [p intValue], (int)[p compare:@"kiwi"]);
    @try { [s deleteCharactersInRange:NSMakeRange(1, 3)]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%lu %d %d\n", (unsigned long)[t count], [t containsObject:@"Apple"], [a containsObject:[[s copy] lowercaseString]]);
    @try { d[p] = [p uppercaseString]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%d %d %d\n", (int)[a indexOfObject:p], [p intValue], (int)[p compare:@"pear 7"]);
    @try { p = [[@"kiwi" componentsSeparatedByString:@"--"] lastObject]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    for (id k in [[d allKeys] sortedArrayUsingSelector:@selector(compare:)]) printf("%s=%s ", [k UTF8String], [[d[k] description] UTF8String]); printf("\n");
    @try { [s deleteCharactersInRange:NSMakeRange(2, 1)]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    for (id k in [[d allKeys] sortedArrayUsingSelector:@selector(compare:)]) printf("%s=%s ", [k UTF8String], [[d[k] description] UTF8String]); printf("\n");
    @try { p = [[[s copy] description] substringFromIndex:1]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%d %d %d\n", (int)[a indexOfObject:[[s copy] description]], [p intValue], (int)[p compare:@"Apple"]);
    @try { a[4] = @"kiwi"; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [p UTF8String]);
    @try { if ([s length] < 60) [s appendString:@"kiwi"]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [p UTF8String]);
    @try { [t removeObject:[[s copy] lowercaseString]]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [s UTF8String]);
    @try { p = [@"fig" substringFromIndex:0]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [[a componentsJoinedByString:@"/"] UTF8String]);
    @try { if ([s length] < 60) [s appendFormat:@"%03d|%.3f", 95, 0.5]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    for (id k in [[d allKeys] sortedArrayUsingSelector:@selector(compare:)]) printf("%s=%s ", [k UTF8String], [[d[k] description] UTF8String]); printf("\n");
    @try { [a removeObjectAtIndex:3]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    for (id k in [[d allKeys] sortedArrayUsingSelector:@selector(compare:)]) printf("%s=%s ", [k UTF8String], [[d[k] description] UTF8String]); printf("\n");
    @try { [a insertObject:[[s copy] description] atIndex:2]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%.3f %d %d\n", [[[s copy] description] doubleValue], [p hasPrefix:@"a"], [p hasSuffix:@"pear 7"]);
    @try { [a insertObject:@"zz top" atIndex:1]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    for (id k in [[d allKeys] sortedArrayUsingSelector:@selector(compare:)]) printf("%s=%s ", [k UTF8String], [[d[k] description] UTF8String]); printf("\n");
    @try { p = [a componentsJoinedByString:@","]; if ([p length] > 30) p = [p substringToIndex:20]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [s UTF8String]);
    @try { p = [[[NSString stringWithFormat:@"%d-%@", 22, p] componentsSeparatedByString:@"a"] lastObject]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [[a componentsJoinedByString:@"/"] UTF8String]);
    @try { [s deleteCharactersInRange:NSMakeRange(0, 5)]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%.3f %d %d\n", [@"a,b,c" doubleValue], [p hasPrefix:@"a"], [p hasSuffix:@"zz top"]);
    @try { [a sortUsingSelector:@selector(compare:)]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%lu %d %d\n", (unsigned long)[t count], [t containsObject:@"a,b,c"], [a containsObject:@"kiwi"]);
    @try { [s deleteCharactersInRange:NSMakeRange(0, 1)]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%lu %d %d\n", (unsigned long)[t count], [t containsObject:p], [a containsObject:p]);
    @try { p = [s substringToIndex:7]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%d %d %d\n", (int)[a indexOfObject:@"Apple"], [p intValue], (int)[p compare:@"Apple"]);
    @try { [d removeObjectForKey:@"zz top"]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%d %d %d\n", (int)[a indexOfObject:@"zz top"], [p intValue], (int)[p compare:@"zz top"]);
    @try { [a removeObject:@"zz top"]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    for (id k in [[d allKeys] sortedArrayUsingSelector:@selector(compare:)]) printf("%s=%s ", [k UTF8String], [[d[k] description] UTF8String]); printf("\n");
    @try { [a insertObject:p atIndex:0]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [s UTF8String]);
    @try { [a sortUsingSelector:@selector(compare:)]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%lu %d %d\n", (unsigned long)[t count], [t containsObject:@"fig"], [a containsObject:@"zz top"]);
    @try { if ([s length] < 60) [s appendFormat:@"%04d|%.0f", -3, 0.125]; } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%.3f %d %d\n", [p doubleValue], [p hasPrefix:@"a"], [p hasSuffix:@"pear 7"]);
    @try { d[@"kiwi"] = @(7); } @catch (NSException *e) { printf("! %s\n", [[e name] UTF8String]); }
    printf("%s\n", [p UTF8String]);
  }
  return 0;
}
