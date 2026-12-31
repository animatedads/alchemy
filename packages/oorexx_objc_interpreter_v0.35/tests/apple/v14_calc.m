#import <Foundation/Foundation.h>
@interface Tok : NSObject { @public int kind; double num; unichar op; } @end
@implementation Tok @end
@interface Calc : NSObject
@property (nonatomic, readonly) NSMutableDictionary<NSString *, NSNumber *> *vars;
- (NSNumber *)run:(NSString *)s error:(NSError * __autoreleasing *)e;
@end
@implementation Calc { NSScanner *_s; NSMutableArray<Tok *> *_t; NSUInteger _i; }
- (instancetype)init { self = [super init]; if (self) _vars = [NSMutableDictionary dictionary]; return self; }
- (double)factor { NSString *w = nil; double d = 0; if ([_s scanString:@"(" intoString:NULL]) { double v = [self sum]; if (![_s scanString:@")" intoString:NULL]) [NSException raise:@"Parse" format:@") expected at %lu", (unsigned long)_s.scanLocation]; return v; }
  if ([_s scanString:@"-" intoString:NULL]) return -[self factor];
  if ([_s scanDouble:&d]) return d; if ([_s scanCharactersFromSet:[NSCharacterSet letterCharacterSet] intoString:&w]) { NSNumber *n = _vars[w]; if (!n) @throw [NSException exceptionWithName:@"Unknown" reason:w userInfo:nil]; return n.doubleValue; }
  @throw [NSException exceptionWithName:@"Parse" reason:[NSString stringWithFormat:@"nothing at %lu", (unsigned long)_s.scanLocation] userInfo:nil]; }
- (double)term { double v = [self factor]; for (;;) { if ([_s scanString:@"*" intoString:NULL]) v *= [self factor]; else if ([_s scanString:@"/" intoString:NULL]) { double d = [self factor]; if (d == 0) @throw [NSException exceptionWithName:@"Zero" reason:nil userInfo:nil]; v /= d; } else return v; } }
- (double)sum { double v = [self term]; while (!_s.isAtEnd) { if ([_s scanString:@"+" intoString:NULL]) v += [self term]; else if ([_s scanString:@"-" intoString:NULL]) v -= [self term]; else break; } return v; }
- (NSNumber *)run:(NSString *)s error:(NSError **)e { NSRange r = [s rangeOfString:@"="]; NSString *name = nil; if (r.location != NSNotFound) { name = [[s substringToIndex:r.location] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]]; s = [s substringFromIndex:NSMaxRange(r)]; }
  _s = [NSScanner scannerWithString:s]; @try { double v = [self sum]; if (!_s.isAtEnd) [NSException raise:@"Parse" format:@"left: %@", [s substringFromIndex:_s.scanLocation]]; NSNumber *n = @(v); if (name) _vars[name] = n; return n; } @catch (NSException *x) { if (e) *e = [NSError errorWithDomain:x.name code:1 userInfo:x.reason ? @{NSLocalizedFailureReasonErrorKey: x.reason} : nil]; return nil; } @finally { _s = nil; } }
@end
static NSString *table(NSArray<NSArray *> *rows) { NSMutableArray *w = [NSMutableArray array]; for (NSArray *r in rows) [r enumerateObjectsUsingBlock:^(id c, NSUInteger i, BOOL *stop) { NSUInteger n = [[c description] length]; if (i >= w.count) [w addObject:@(n)]; else if ([w[i] unsignedIntegerValue] < n) w[i] = @(n); }];
  NSMutableString *o = [NSMutableString string]; for (NSArray *r in rows) { NSMutableArray *l = [NSMutableArray array]; for (NSUInteger i = 0; i < r.count; i++) [l addObject:[[r[i] description] stringByPaddingToLength:[w[i] unsignedIntegerValue] withString:@"." startingAtIndex:0]]; [o appendFormat:@"|%@|\n", [l componentsJoinedByString:@"|"]]; } return o; }
int main(void) { @autoreleasepool {
  Calc *c = [Calc new]; NSMutableArray *rows = [NSMutableArray arrayWithObject:@[@"input", @"answer"]];
  for (NSString *s in @[@"x = 3 + 4 * 2", @"(x - 1) / 4", @"-x * -(2 + 1)", @"1 / (x - 11)", @"y + 1", @"2 +", @"(1 + 2", @"7 7", @"half = x/2", @"half * half", @"1e3 - .5"]) { NSError *e = nil; NSNumber *n = [c run:s error:&e]; [rows addObject:@[s, n ? n.stringValue : [NSString stringWithFormat:@"%@ (%@)", e.domain, e.localizedFailureReason ?: @"-"]]]; }
  printf("%s", table(rows).UTF8String); printf("%s\n", [[c.vars.allKeys sortedArrayUsingSelector:@selector(compare:)] componentsJoinedByString:@","].UTF8String);
  NSNumberFormatter *f = [NSNumberFormatter new]; f.locale = [NSLocale localeWithLocaleIdentifier:@"en_US"]; f.numberStyle = NSNumberFormatterCurrencyStyle; printf("%s %s\n", [f stringFromNumber:@1234.5].UTF8String, [f stringFromNumber:@-0.126].UTF8String); f.numberStyle = NSNumberFormatterPercentStyle; printf("%s\n", [f stringFromNumber:@0.256].UTF8String);
  NSDecimalNumber *p = [NSDecimalNumber decimalNumberWithString:@"19.99"], *q = [NSDecimalNumber decimalNumberWithMantissa:175 exponent:-3 isNegative:NO]; NSDecimalNumberHandler *h = [NSDecimalNumberHandler decimalNumberHandlerWithRoundingMode:NSRoundBankers scale:2 raiseOnExactness:NO raiseOnOverflow:NO raiseOnUnderflow:NO raiseOnDivideByZero:YES];
  NSDecimalNumber *t = [p decimalNumberByMultiplyingBy:q withBehavior:h]; printf("%s %s %s\n", t.stringValue.UTF8String, [p decimalNumberByAdding:t].stringValue.UTF8String, [[p decimalNumberByDividingBy:[NSDecimalNumber decimalNumberWithString:@"3"]] decimalNumberByRoundingAccordingToBehavior:h].stringValue.UTF8String);
  NSMutableString *m = [@"The quick brown fox" mutableCopy]; [m replaceOccurrencesOfString:@"o" withString:@"0" options:0 range:NSMakeRange(0, m.length)]; __block int words = 0; [m enumerateSubstringsInRange:NSMakeRange(0, m.length) options:NSStringEnumerationByWords usingBlock:^(NSString *w, NSRange r, NSRange e, BOOL *stop) { words++; if ([w hasPrefix:@"br"]) *stop = YES; }]; printf("%s %d\n", m.UTF8String, words);
} return 0; }
