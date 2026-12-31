#import <Foundation/Foundation.h>
/* invoices: value objects, builders, errors that carry errors, a template, rounding */
@class Line;
@interface Invoice : NSObject <NSCopying>
@property (nonatomic, readonly, copy) NSString *number; @property (nonatomic, readonly, copy) NSArray<Line *> *lines; @property (nonatomic, readonly) NSDecimalNumber *net, *tax, *gross;
+ (nullable instancetype)invoiceWithNumber:(NSString *)n build:(void (^)(NSMutableArray<Line *> *lines))b error:(NSError **)e;
- (NSString *)render:(NSString *)t;
@end
@interface Line : NSObject @property (copy) NSString *text; @property (strong) NSDecimalNumber *price; @property NSInteger count; @property double rate; + (Line *):(NSString *)t :(NSString *)p :(NSInteger)n :(double)r; - (NSDecimalNumber *)amount; @end
@implementation Line
+ (Line *):(NSString *)t :(NSString *)p :(NSInteger)n :(double)r { Line *l = [self new]; l.text = t; l.price = [NSDecimalNumber decimalNumberWithString:p]; l.count = n; l.rate = r; return l; }
- (NSDecimalNumber *)amount { return [self.price decimalNumberByMultiplyingBy:(NSDecimalNumber *)[NSDecimalNumber numberWithInteger:self.count]]; }
@end
static NSDecimalNumber *cents(NSDecimalNumber *d) { static NSDecimalNumberHandler *h; if (!h) h = [NSDecimalNumberHandler decimalNumberHandlerWithRoundingMode:NSRoundBankers scale:2 raiseOnExactness:NO raiseOnOverflow:NO raiseOnUnderflow:NO raiseOnDivideByZero:YES]; return [d decimalNumberByRoundingAccordingToBehavior:h]; }
@implementation Invoice
+ (instancetype)invoiceWithNumber:(NSString *)n build:(void (^)(NSMutableArray *))b error:(NSError **)e {
  NSMutableArray *l = [NSMutableArray array]; b(l);
  NSIndexSet *bad = [l indexesOfObjectsPassingTest:^BOOL(Line *x, NSUInteger i, BOOL *s) { return x.count <= 0 || [x.price isEqual:[NSDecimalNumber notANumber]]; }];
  if (bad.count || !l.count) { if (e) { NSError *u = [NSError errorWithDomain:@"Line" code:bad.firstIndex == NSNotFound ? -1 : (NSInteger)bad.firstIndex userInfo:nil]; *e = [NSError errorWithDomain:@"Invoice" code:7 userInfo:@{NSUnderlyingErrorKey: u, NSLocalizedDescriptionKey: [NSString stringWithFormat:@"%@: %lu bad", n, (unsigned long)bad.count], NSLocalizedRecoverySuggestionErrorKey: @"look again"}]; } return nil; }
  Invoice *i = [[self alloc] init]; if (i) { i->_number = [n copy]; i->_lines = [l copy]; } return i;
}
- (id)copyWithZone:(NSZone *)z { return self; }
- (NSDecimalNumber *)net { NSDecimalNumber *s = [NSDecimalNumber zero]; for (Line *l in _lines) s = [s decimalNumberByAdding:l.amount]; return s; }
- (NSDecimalNumber *)tax { NSMutableDictionary *by = [NSMutableDictionary dictionary]; for (Line *l in _lines) { NSNumber *k = @(l.rate); by[k] = [by[k] ?: NSDecimalNumber.zero decimalNumberByAdding:l.amount]; } __block NSDecimalNumber *t = NSDecimalNumber.zero; [by enumerateKeysAndObjectsUsingBlock:^(NSNumber *k, NSDecimalNumber *v, BOOL *stop) { t = [t decimalNumberByAdding:cents([v decimalNumberByMultiplyingBy:[NSDecimalNumber decimalNumberWithString:k.stringValue]])]; }]; return t; }
- (NSDecimalNumber *)gross { return [self.net decimalNumberByAdding:self.tax]; }
- (NSString *)render:(NSString *)t {
  NSMutableString *o = [NSMutableString string]; NSScanner *s = [NSScanner scannerWithString:t]; s.charactersToBeSkipped = nil; NSString *p = nil, *k = nil;
  while (!s.isAtEnd) { if ([s scanUpToString:@"{" intoString:&p]) [o appendString:p]; if ([s scanString:@"{" intoString:NULL]) { [s scanUpToString:@"}" intoString:&k]; [s scanString:@"}" intoString:NULL]; id v = [self valueForKeyPath:k]; [o appendString:[v isKindOfClass:[NSDecimalNumber class]] ? [NSString stringWithFormat:@"%.2f", [v doubleValue]] : [v description]]; } }
  return o;
}
@end
int main(void) {
  @autoreleasepool {
    NSError *e = nil;
    Invoice *i = [Invoice invoiceWithNumber:@"A-17" build:^(NSMutableArray<Line *> *l) { [l addObject:[Line :@"Bolts" :@"0.125" :7 :0.2]]; [l addObject:[Line :@"Book" :@"12.99" :2 :0.05]]; [l addObject:[Line :@"Saw" :@"30.10" :1 :0.2]]; } error:&e];
    printf("%s\n", [i render:@"No {number}: net {net}, tax {tax}, total {gross} ({lines.@count} lines, most {lines.@max.count})"].UTF8String); printf("%s %s %s\n", i.net.stringValue.UTF8String, i.tax.stringValue.UTF8String, i.gross.stringValue.UTF8String); printf("%d\n", [i copy] == i);
    Invoice *j = [Invoice invoiceWithNumber:@"A-18" build:^(NSMutableArray<Line *> *l) { [l addObject:[Line :@"ok" :@"1" :1 :0]]; [l addObject:[Line :@"none" :@"1" :0 :0]]; [l addObject:[Line :@"nan" :@"x" :1 :0]]; } error:&e];
    printf("%s|%s|%ld|%s %ld\n", j ? "made" : "no", e.localizedDescription.UTF8String, (long)e.code, [e.userInfo[NSUnderlyingErrorKey] domain].UTF8String, (long)[e.userInfo[NSUnderlyingErrorKey] code]); printf("%s\n", e.localizedRecoverySuggestion.UTF8String);
    for (NSString *x in @[@"2.345", @"2.355", @"-2.345", @"1e3", @"0.005"]) printf("%s ", cents([NSDecimalNumber decimalNumberWithString:x]).stringValue.UTF8String); printf("\n");
    @try { [[NSDecimalNumber one] decimalNumberByDividingBy:NSDecimalNumber.zero]; } @catch (NSException *x) { printf("%s\n", x.name.UTF8String); }
  }
  return 0;
}
