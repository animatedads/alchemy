#import <Foundation/Foundation.h>
/* a stock room: protocols, categories, predicates, grouping, a table */
@protocol Priced <NSObject>
@required
- (NSDecimalNumber *)price;
@optional
- (NSString *)remark;
@end
typedef NS_ENUM(NSInteger, Shelf) { ShelfTop = 1, ShelfMiddle, ShelfBottom };
@interface Item : NSObject <Priced, NSCopying>
@property (nonatomic, copy, readonly) NSString *name;
@property (nonatomic, strong) NSDecimalNumber *price;
@property (nonatomic, assign) NSUInteger count;
@property (nonatomic, assign) Shelf shelf;
@property (nonatomic, copy, nullable) NSSet<NSString *> *tags;
- (instancetype)initWithName:(NSString *)name price:(NSString *)price count:(NSUInteger)n shelf:(Shelf)s NS_DESIGNATED_INITIALIZER;
- (instancetype)init NS_UNAVAILABLE;
+ (instancetype)itemFromLine:(NSString *)line error:(NSError **)error;
@end
static NSString *const StockErrorDomain = @"StockErrorDomain";
@implementation Item
- (instancetype)initWithName:(NSString *)name price:(NSString *)price count:(NSUInteger)n shelf:(Shelf)s {
  if ((self = [super init])) { _name = [name copy]; _price = [NSDecimalNumber decimalNumberWithString:price]; _count = n; _shelf = s; }
  return self;
}
- (instancetype)init { @throw [NSException exceptionWithName:NSInternalInconsistencyException reason:@"use the other one" userInfo:nil]; }
+ (instancetype)itemFromLine:(NSString *)line error:(NSError **)error {
  NSArray<NSString *> *f = [line componentsSeparatedByString:@";"];
  if (f.count != 4) {
    if (error) *error = [NSError errorWithDomain:StockErrorDomain code:f.count userInfo:@{NSLocalizedDescriptionKey: [NSString stringWithFormat:@"%lu fields in \"%@\"", (unsigned long)f.count, line]}];
    return nil;
  }
  NSCharacterSet *ws = NSCharacterSet.whitespaceCharacterSet;
  Item *i = [[self alloc] initWithName:[f[0] stringByTrimmingCharactersInSet:ws] price:[f[1] stringByTrimmingCharactersInSet:ws] count:(NSUInteger)f[2].integerValue shelf:f[3].integerValue];
  return i;
}
- (id)copyWithZone:(NSZone *)zone { Item *c = [[Item allocWithZone:zone] initWithName:self.name price:self.price.stringValue count:self.count shelf:self.shelf]; c.tags = self.tags; return c; }
- (BOOL)isEqual:(id)o { return [o isKindOfClass:[Item class]] && [[o name] isEqual:self.name]; }
- (NSUInteger)hash { return self.name.hash; }
- (NSString *)description { return [NSString stringWithFormat:@"<%@ %@ x%lu>", self.class, self.name, (unsigned long)self.count]; }
@end
@interface NSArray (Grouping)
- (NSDictionary *)grouped:(id<NSCopying> (^)(id))key;
@end
@implementation NSArray (Grouping)
- (NSDictionary *)grouped:(id<NSCopying> (^)(id))key {
  NSMutableDictionary *d = [NSMutableDictionary dictionary];
  for (id x in self) { id k = key(x); if (!d[k]) d[k] = [NSMutableArray array]; [d[k] addObject:x]; }
  return d;
}
@end
int main(int argc, const char *argv[]) {
  @autoreleasepool {
    NSString *text = @"nails ; 0.05; 1200;3\nhammer;12.50;4;1\n\nsaw;19.99;2;1\nglue;3.75;0;2\nbroken line\ntape;2.20;15;2";
    NSMutableArray<Item *> *all = [NSMutableArray array];
    for (NSString *l in [text componentsSeparatedByCharactersInSet:NSCharacterSet.newlineCharacterSet]) {
      if (!l.length) continue;
      NSError *e = nil; Item *i = [Item itemFromLine:l error:&e];
      if (i) [all addObject:i]; else NSLog(@"skipped: %@ (%@ %ld)", e.localizedDescription, e.domain, (long)e.code);
    }
    [all sortUsingDescriptors:@[[NSSortDescriptor sortDescriptorWithKey:@"shelf" ascending:YES], [NSSortDescriptor sortDescriptorWithKey:@"price" ascending:NO]]];
    for (Item *i in all) printf("%-8s%8s%6lu%3ld\n", i.name.UTF8String, i.price.stringValue.UTF8String, (unsigned long)i.count, (long)i.shelf);
    NSDecimalNumber *sum = NSDecimalNumber.zero;
    for (Item *i in all) sum = [sum decimalNumberByAdding:[i.price decimalNumberByMultiplyingBy:[NSDecimalNumber decimalNumberWithMantissa:i.count exponent:0 isNegative:NO]]];
    printf("worth %s\n", sum.stringValue.UTF8String);
    NSDictionary *by = [all grouped:^id<NSCopying>(Item *i) { return @(i.shelf); }];
    for (NSNumber *k in [by.allKeys sortedArrayUsingSelector:@selector(compare:)]) printf("%d: %s\n", k.intValue, [[[by[k] valueForKey:@"name"] componentsJoinedByString:@", "] UTF8String]);
    NSArray *few = [all filteredArrayUsingPredicate:[NSPredicate predicateWithFormat:@"count < %d AND price > %@", 5, [NSDecimalNumber decimalNumberWithString:@"3"]]];
    NSLog(@"few: %@", few);
    printf("%s %s\n", [[all valueForKeyPath:@"@sum.count"] description].UTF8String, [[all valueForKeyPath:@"@max.price"] description].UTF8String);
    Item *c = [all[0] copy]; c.tags = [NSSet setWithObjects:@"sharp", nil];
    printf("%d %d %d\n", [c isEqual:all[0]], c == all[0], [[NSSet setWithArray:all] containsObject:c]);
    printf("%d %d\n", [c conformsToProtocol:@protocol(Priced)], [c respondsToSelector:@selector(remark)]);
    @try { [[Item alloc] performSelector:@selector(init)]; } @catch (NSException *x) { printf("%s: %s\n", x.name.UTF8String, x.reason.UTF8String); }
    NSUInteger at = [all indexOfObjectPassingTest:^BOOL(Item *o, NSUInteger i, BOOL *stop) { return o.count == 0; }];
    printf("empty at %lu\n", (unsigned long)at);
    [all enumerateObjectsWithOptions:NSEnumerationReverse usingBlock:^(Item *o, NSUInteger i, BOOL *stop) { if (i == 2) *stop = YES; printf("%lu%s", (unsigned long)i, *stop ? "\n" : " "); }];
  }
  return 0;
}
