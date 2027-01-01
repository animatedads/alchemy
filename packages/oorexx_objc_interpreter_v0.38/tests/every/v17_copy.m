#import <Foundation/Foundation.h>
/* copies of what is not a string or a collection */
int main(void) {
  @autoreleasepool {
    NSDateFormatter *f = [NSDateFormatter new]; f.locale = [NSLocale localeWithLocaleIdentifier:@"en_US_POSIX"]; f.timeZone = [NSTimeZone timeZoneForSecondsFromGMT:0]; f.dateFormat = @"yyyy";
    NSDateFormatter *g = [f copy]; g.dateFormat = @"MM/yyyy"; NSDate *d = [NSDate dateWithTimeIntervalSince1970:86400 * 40];
    printf("%s %s\n", [f stringFromDate:d].UTF8String, [g stringFromDate:d].UTF8String);
    NSMapTable *m = [NSMapTable strongToStrongObjectsMapTable]; [m setObject:@"one" forKey:@1]; NSMapTable *n = [m copy]; [n setObject:@"two" forKey:@2]; printf("%lu %lu %s\n", (unsigned long)m.count, (unsigned long)n.count, [[n objectForKey:@1] UTF8String]);
    NSMutableCharacterSet *s = [[NSCharacterSet characterSetWithCharactersInString:@"ab"] mutableCopy]; NSCharacterSet *t = [s copy]; [s addCharactersInString:@"c"]; printf("%d %d\n", [s characterIsMember:'c'], [t characterIsMember:'c']);
    NSURLComponents *c = [NSURLComponents componentsWithString:@"http://a.b/c?d=e"], *e = [c copy]; e.host = @"x.y"; printf("%s %s\n", c.string.UTF8String, e.string.UTF8String);
    NSUUID *u = [NSUUID UUID]; NSDictionary *k = @{u: @"u", [NSNull null]: @"null", [NSLocale localeWithLocaleIdentifier:@"en_GB"].localeIdentifier: @"l"}; printf("%s %s\n", [k[[u copy]] UTF8String], [k[[NSNull null]] UTF8String]);
    NSCountedSet *w = [NSCountedSet setWithArray:@[@"a", @"a", @"b"]]; NSCountedSet *v = [w copy]; [w addObject:@"b"]; printf("%d %lu\n", [v isKindOfClass:[NSCountedSet class]], (unsigned long)[v countForObject:@"b"]);
  }
  return 0;
}
