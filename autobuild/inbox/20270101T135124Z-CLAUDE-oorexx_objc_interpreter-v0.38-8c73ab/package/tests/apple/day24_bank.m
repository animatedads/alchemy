#import <Foundation/Foundation.h>
#include <stdbool.h>
// bank: decimal money, errors, transactions, statements, KVC collection operators, exceptions
extern NSString *const BankErrorDomain; NSString *const BankErrorDomain = @"Bank";
enum : NSInteger { BankErrorFunds = 1, BankErrorAccount, BankErrorAmount };
@interface Entry : NSObject @property (nonatomic, readonly) NSDate *date; @property (nonatomic, readonly) NSDecimalNumber *amount; @property (nonatomic, readonly, copy) NSString *memo; + (instancetype)entry:(NSString *)amount on:(NSString *)day memo:(NSString *)memo; @property (class, nonatomic, readonly) NSDateFormatter *formatter; @end
@implementation Entry
+ (NSDateFormatter *)formatter { static NSDateFormatter *f; if (!f) { f = [[NSDateFormatter alloc] init]; f.locale = [[NSLocale alloc] initWithLocaleIdentifier:@"en_US_POSIX"]; f.timeZone = [NSTimeZone timeZoneForSecondsFromGMT:0]; f.dateFormat = @"yyyy-MM-dd"; } return f; }
+ (instancetype)entry:(NSString *)a on:(NSString *)day memo:(NSString *)m { Entry *e = [self new]; e->_amount = [NSDecimalNumber decimalNumberWithString:a]; e->_date = [self.formatter dateFromString:day]; e->_memo = [m copy]; return e; }
- (NSString *)description { return [NSString stringWithFormat:@"%@ %8s %@", [Entry.formatter stringFromDate:_date], _amount.stringValue.UTF8String, _memo]; }
- (NSString *)month { return [[Entry.formatter stringFromDate:_date] substringToIndex:7]; }
@end
@interface Account : NSObject { NSMutableArray<Entry *> *_entries; } @property (copy) NSString *number; @property (readonly) NSDecimalNumber *balance; @property (readonly, copy) NSArray<Entry *> *entries; - (BOOL)post:(Entry *)e error:(NSError **)err; @end
@implementation Account
- (instancetype)initWithNumber:(NSString *)n { if ((self = [super init])) { _number = [n copy]; _entries = [NSMutableArray array]; } return self; }
- (NSArray *)entries { return [_entries copy]; }
- (NSDecimalNumber *)balance { NSDecimalNumber *s = NSDecimalNumber.zero; for (Entry *e in _entries) s = [s decimalNumberByAdding:e.amount]; return s; }
- (BOOL)post:(Entry *)e error:(NSError **)err {
  if ([e.amount isEqual:NSDecimalNumber.notANumber] || [e.amount compare:@0] == NSOrderedSame) { if (err) *err = [NSError errorWithDomain:BankErrorDomain code:BankErrorAmount userInfo:@{ NSLocalizedDescriptionKey : @"Not an amount", NSLocalizedRecoverySuggestionErrorKey : @"Type a number" }]; return NO; }
  if ([[self.balance decimalNumberByAdding:e.amount] compare:@0] == NSOrderedAscending) { if (err) *err = [NSError errorWithDomain:BankErrorDomain code:BankErrorFunds userInfo:@{ NSLocalizedDescriptionKey : [NSString stringWithFormat:@"%@ has only %@", self.number, self.balance] }]; return NO; }
  NSUInteger i = [_entries indexOfObject:e inSortedRange:NSMakeRange(0, _entries.count) options:NSBinarySearchingInsertionIndex | NSBinarySearchingLastEqual usingComparator:^NSComparisonResult(Entry *a, Entry *b) { return [a.date compare:b.date]; }]; [_entries insertObject:e atIndex:i]; return YES; }
@end
@interface Bank : NSObject - (Account *)open:(NSString *)n; - (BOOL)move:(NSString *)amount from:(NSString *)a to:(NSString *)b on:(NSString *)day error:(NSError *__autoreleasing *)err; @end
@implementation Bank { NSMutableDictionary<NSString *, Account *> *_a; }
- (Account *)open:(NSString *)n { if (!_a) _a = [@{} mutableCopy]; NSAssert(!_a[n], @"%@ is open", n); return _a[n] = [[Account alloc] initWithNumber:n]; }
- (BOOL)move:(NSString *)amount from:(NSString *)x to:(NSString *)y on:(NSString *)day error:(NSError **)err {
  Account *a = _a[x], *b = _a[y]; if (!a || !b) { if (err != NULL) *err = [NSError errorWithDomain:BankErrorDomain code:BankErrorAccount userInfo:@{ @"account" : a ? y : x }]; return NO; }
  if (![a post:[Entry entry:[@"-" stringByAppendingString:amount] on:day memo:[@"to " stringByAppendingString:y]] error:err]) return NO; return [b post:[Entry entry:amount on:day memo:[@"from " stringByAppendingString:x]] error:err]; }
@end
int main(void) { @autoreleasepool {
  Bank *bank = [Bank new]; Account *a = [bank open:@"A-1"], *b = [bank open:@"B-2"]; NSError *e;
  [a post:[Entry entry:@"100.00" on:@"2026-01-31" memo:@"salary"] error:NULL]; [a post:[Entry entry:@"-19.99" on:@"2026-02-01" memo:@"books"] error:NULL]; [a post:[Entry entry:@"0.10" on:@"2026-01-15" memo:@"interest"] error:NULL]; [a post:[Entry entry:@"0.20" on:@"2026-01-15" memo:@"more"] error:NULL];
  printf("%s\n", a.balance.stringValue.UTF8String); if (![bank move:@"200" from:@"A-1" to:@"B-2" on:@"2026-03-01" error:&e]) printf("%ld %s\n", (long)e.code, e.localizedDescription.UTF8String); if (![bank move:@"1" from:@"A-1" to:@"C" on:@"2026-03-01" error:&e]) printf("%ld %s\n", (long)e.code, [e.userInfo[@"account"] UTF8String]);
  printf("%d\n", [bank move:@"30.31" from:@"A-1" to:@"B-2" on:@"2026-02-28" error:&e]); if (![a post:[Entry entry:@"x" on:@"2026-01-01" memo:@""] error:&e]) printf("%s / %s\n", e.localizedDescription.UTF8String, e.localizedRecoverySuggestion.UTF8String);
  for (Entry *x in a.entries) printf("%s\n", x.description.UTF8String); printf("%s = %s\n", a.balance.stringValue.UTF8String, [[a valueForKeyPath:@"entries.@sum.amount"] description].UTF8String); printf("%s %s\n", [[a valueForKeyPath:@"entries.@max.amount"] stringValue].UTF8String, [[Entry.formatter stringFromDate:[a valueForKeyPath:@"entries.@min.date"]] UTF8String]);
  NSMutableDictionary *months = [NSMutableDictionary dictionary]; for (Entry *x in a.entries) { NSDecimalNumber *s = months[[x valueForKey:@"month"]] ?: [NSDecimalNumber zero]; months[[x valueForKey:@"month"]] = [s decimalNumberByAdding:x.amount]; } for (NSString *m in [[months allKeys] sortedArrayUsingSelector:@selector(compare:)]) printf("%s %s\n", m.UTF8String, [months[m] stringValue].UTF8String);
  NSDecimalNumberHandler *h = [NSDecimalNumberHandler decimalNumberHandlerWithRoundingMode:NSRoundBankers scale:2 raiseOnExactness:NO raiseOnOverflow:NO raiseOnUnderflow:NO raiseOnDivideByZero:YES]; NSDecimalNumber *third = [b.balance decimalNumberByDividingBy:[NSDecimalNumber decimalNumberWithString:@"3"] withBehavior:h]; printf("%s %s\n", third.stringValue.UTF8String, [[b.balance decimalNumberByMultiplyingBy:[NSDecimalNumber decimalNumberWithString:@"0.175"] withBehavior:h] stringValue].UTF8String);
  @try { [b.balance decimalNumberByDividingBy:NSDecimalNumber.zero withBehavior:h]; } @catch (NSException *x) { printf("%s\n", x.name.UTF8String); } @try { [bank open:@"A-1"]; } @catch (NSException *x) { printf("%s: %s\n", x.name.UTF8String, x.reason.UTF8String); }
} return 0; }
