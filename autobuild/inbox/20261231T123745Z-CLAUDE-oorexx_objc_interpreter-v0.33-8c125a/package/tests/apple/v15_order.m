#import <Foundation/Foundation.h>
@interface Money : NSObject <NSCopying> @property (nonatomic, readonly) NSDecimalNumber *amount; @property (nonatomic, readonly, copy) NSString *code; - (instancetype)initWithAmount:(NSString *)a code:(NSString *)c; - (Money *)times:(NSUInteger)n; - (Money *)plus:(Money *)o; @end
@implementation Money
- (instancetype)initWithAmount:(NSString *)a code:(NSString *)c { if ((self = [super init])) { _amount = [NSDecimalNumber decimalNumberWithString:a locale:nil]; _code = [c copy]; } return self; }
- (id)copyWithZone:(NSZone *)z { return self; }
- (Money *)times:(NSUInteger)n { return [[Money alloc] initWithAmount:[_amount decimalNumberByMultiplyingBy:(NSDecimalNumber *)[NSDecimalNumber numberWithUnsignedInteger:n]].stringValue code:_code]; }
- (Money *)plus:(Money *)o { NSParameterAssert([o.code isEqualToString:_code]); return [[Money alloc] initWithAmount:[_amount decimalNumberByAdding:o.amount].stringValue code:_code]; }
- (NSString *)description { NSNumberFormatter *f = [NSNumberFormatter new]; f.numberStyle = NSNumberFormatterCurrencyStyle; f.locale = [NSLocale localeWithLocaleIdentifier:@"en_US"]; f.currencyCode = _code; return [f stringFromNumber:_amount]; }
- (BOOL)isEqual:(id)o { return o == self || ([o isKindOfClass:Money.class] && [[o amount] isEqualToNumber:_amount] && [[(Money *)o code] isEqual:_code]); } - (NSUInteger)hash { return _amount.hash; }
@end
typedef NS_OPTIONS(NSUInteger, Flags) { FlagGift = 1 << 0, FlagFragile = 1 << 1, FlagExpress = 1 << 2 };
@interface Line : NSObject @property (copy) NSString *title; @property NSUInteger count; @property (strong) Money *price; @property Flags flags; @end
@implementation Line - (Money *)total { return [self.price times:self.count]; } - (id)valueForUndefinedKey:(NSString *)k { return [NSString stringWithFormat:@"<no %@>", k]; } @end
@interface Order : NSObject <NSFastEnumeration> @property (readonly) NSUInteger number; @property (nonatomic, copy) NSString *note; @end
@implementation Order { NSMutableArray<Line *> *_lines; } static NSUInteger next = 100;
- (instancetype)init { if ((self = [super init])) { _number = next++; _lines = [NSMutableArray new]; } return self; }
- (Order *(^)(NSString *, NSUInteger, NSString *, Flags))add { return ^(NSString *t, NSUInteger n, NSString *p, Flags f) { Line *l = [Line new]; l.title = t; l.count = n; l.price = [[Money alloc] initWithAmount:p code:@"EUR"]; l.flags = f; [self->_lines addObject:l]; return self; }; }
- (Money *)total { Money *m = [[Money alloc] initWithAmount:@"0" code:@"EUR"]; for (Line *l in _lines) m = [m plus:l.total]; return m; }
- (NSUInteger)countByEnumeratingWithState:(NSFastEnumerationState *)s objects:(__unsafe_unretained id *)b count:(NSUInteger)n { return [_lines countByEnumeratingWithState:s objects:b count:n]; }
- (Line *)objectAtIndexedSubscript:(NSUInteger)i { return _lines[i]; }
@end
int main(void) { @autoreleasepool {
  Order *o = [Order new].add(@"Teapot", 1, @"24.95", FlagFragile | FlagGift).add(@"Cup", 6, @"3.10", FlagFragile).add(@"Tea", 2, @"7.5", 0); o.note = @"  ring the  bell ";
  for (Line *l in o) { NSMutableArray *f = [NSMutableArray array]; [@[@"gift", @"fragile", @"express"] enumerateObjectsUsingBlock:^(id x, NSUInteger i, BOOL *stop) { if (l.flags & (1 << i)) [f addObject:x]; }]; printf("%-8s %2lu x %8s = %9s %s\n", l.title.UTF8String, (unsigned long)l.count, l.price.description.UTF8String, l.total.description.UTF8String, [f componentsJoinedByString:@"+"].UTF8String); }
  printf("%lu: %s\n", (unsigned long)o.number, o.total.description.UTF8String); printf("%s %d %d\n", [[o[0] valueForKey:@"colour"] UTF8String], [o[1].total isEqual:[[Money alloc] initWithAmount:@"18.600" code:@"EUR"]], [o[1].total hash] == [[[Money alloc] initWithAmount:@"18.6" code:@"EUR"] hash]);
  @try { [o.total plus:[[Money alloc] initWithAmount:@"1" code:@"USD"]]; } @catch (NSException *e) { printf("%s\n", e.name.UTF8String); }
  NSArray *w = [[o.note componentsSeparatedByCharactersInSet:NSCharacterSet.whitespaceCharacterSet] filteredArrayUsingPredicate:[NSPredicate predicateWithFormat:@"length > 0"]]; printf("%s|\n", [[w componentsJoinedByString:@" "] capitalizedString].UTF8String);
  NSDictionary *by = [NSDictionary dictionaryWithObjects:@[o[0], o[1], o[2]] forKeys:[@[o[0], o[1], o[2]] valueForKey:@"title"]]; printf("%s\n", [[by keysSortedByValueUsingComparator:^NSComparisonResult(Line *a, Line *b) { return [b.total.amount compare:a.total.amount]; }] componentsJoinedByString:@">"].UTF8String);
  printf("%s %s\n", [[@[o[0], o[1], o[2]] valueForKeyPath:@"@sum.count"] description].UTF8String, [[@[o[0], o[1], o[2]] valueForKeyPath:@"@max.price.amount"] description].UTF8String);
  NSProxy *none = nil; printf("%d\n", [none isProxy]); char big[64]; snprintf(big, sizeof big, "%05.1f|%+d|%#x|%-5s|%c", 3.14159, 7, 255, "ab", 'z'); printf("%s\n", big); printf("%s\n", [[NSString stringWithFormat:@"%3$@ %1$@ %2$05d", @"a", 42, @"c"] UTF8String]);
} return 0; }
