#import <Foundation/Foundation.h>
NS_ASSUME_NONNULL_BEGIN
@interface LogEntry : NSObject
@property (nonatomic, readonly) NSDate *when; @property (nonatomic, readonly, copy) NSString *level, *text;
+ (nullable instancetype)entryWithLine:(NSString *)line;
@end
NS_ASSUME_NONNULL_END
@implementation LogEntry
+ (instancetype)entryWithLine:(NSString *)line {
  static NSRegularExpression *re; static NSISO8601DateFormatter *iso; if (!re) { re = [NSRegularExpression regularExpressionWithPattern:@"^(\\S+)\\s+\\[(\\w+)\\]\\s+(.*)$" options:0 error:NULL]; iso = [NSISO8601DateFormatter new]; }
  NSTextCheckingResult *m = [re firstMatchInString:line options:0 range:NSMakeRange(0, line.length)]; if (!m) return nil; NSDate *d = [iso dateFromString:[line substringWithRange:[m rangeAtIndex:1]]]; if (!d) return nil;
  LogEntry *e = [self new]; e->_when = d; e->_level = [[line substringWithRange:[m rangeAtIndex:2]] lowercaseString]; e->_text = [line substringWithRange:[m rangeAtIndex:3]]; return e; }
- (NSString *)description { return [NSString stringWithFormat:@"%@ %@: %@", self.when, self.level, self.text]; }
- (NSComparisonResult)compare:(LogEntry *)o { return [self.when compare:o.when]; }
@end
@interface Report : NSObject { NSMapTable *_byLevel; NSCountedSet *_words; } @property (nonatomic, copy) NSArray<LogEntry *> *entries; @end
@implementation Report
- (void)setEntries:(NSArray *)e { _entries = [[e sortedArrayUsingSelector:@selector(compare:)] copy]; _byLevel = [NSMapTable strongToStrongObjectsMapTable]; _words = [NSCountedSet set];
  for (LogEntry *x in _entries) { NSMutableArray *a = [_byLevel objectForKey:x.level]; if (!a) [_byLevel setObject:a = [NSMutableArray array] forKey:x.level]; [a addObject:x]; [x.text enumerateSubstringsInRange:NSMakeRange(0, x.text.length) options:NSStringEnumerationByWords usingBlock:^(NSString *w, NSRange r, NSRange er, BOOL *stop) { if (w.length > 3) [self->_words addObject:w.lowercaseString]; }]; } }
- (NSArray *)top:(NSUInteger)n { NSArray *a = [_words.allObjects sortedArrayUsingComparator:^(id x, id y) { NSUInteger p = [self->_words countForObject:x], q = [self->_words countForObject:y]; if (p != q) return p > q ? NSOrderedAscending : NSOrderedDescending; return [x compare:y]; }]; return [a subarrayWithRange:NSMakeRange(0, MIN(n, a.count))]; }
- (void)print { for (NSString *l in [[_byLevel.keyEnumerator allObjects] sortedArrayUsingSelector:@selector(compare:)]) printf("%-6s %lu\n", l.UTF8String, (unsigned long)[[_byLevel objectForKey:l] count]); NSDateInterval *i = [[NSDateInterval alloc] initWithStartDate:self.entries.firstObject.when endDate:self.entries.lastObject.when]; NSNumberFormatter *f = [NSNumberFormatter new]; f.locale = [NSLocale localeWithLocaleIdentifier:@"en_US"]; f.minimumFractionDigits = 1; f.maximumFractionDigits = 1; f.minimumIntegerDigits = 1; f.positiveSuffix = @" min"; printf("%s\n", [f stringFromNumber:@(i.duration / 60)].UTF8String); }
@end
int main(void) { @autoreleasepool {
  NSString *text = @"2026-12-26T09:15:00Z [ERROR] Disk quota reached\n2026-12-26T09:00:30Z [info] Server started\nrubbish\n2026-12-26T09:05:00+01:00 [warn] Disk almost full: 91%\r\n\n2026-12-26T09:20:15Z   [INFO]   Disk cleaned, server happy\n";
  NSMutableArray *all = [NSMutableArray array]; __block int bad = 0; [text enumerateLinesUsingBlock:^(NSString *l, BOOL *stop) { if (!l.length) return; LogEntry *e = [LogEntry entryWithLine:l]; if (e) [all addObject:e]; else bad++; }];
  Report *r = [Report new]; r.entries = all; for (LogEntry *e in r.entries) printf("%s\n", e.description.UTF8String); [r print]; printf("%d bad; top %s\n", bad, [[r top:3] componentsJoinedByString:@", "].UTF8String);
  NSData *d = [NSJSONSerialization dataWithJSONObject:[r.entries valueForKeyPath:@"@distinctUnionOfObjects.level"] options:0 error:NULL]; printf("%lu\n", (unsigned long)[[NSJSONSerialization JSONObjectWithData:d options:0 error:NULL] count]);
  NSArray *errs = [r.entries filteredArrayUsingPredicate:[NSPredicate predicateWithFormat:@"level IN %@ AND when > %@", @[@"error", @"warn"], [NSDate dateWithTimeIntervalSince1970:1798275600]]]; printf("%lu %s\n", (unsigned long)errs.count, [errs.firstObject text].UTF8String);
  printf("%s\n", [[r.entries.firstObject dictionaryWithValuesForKeys:@[@"level", @"text"]] description].UTF8String); NSLog(@"%@", r.entries);
} return 0; }
