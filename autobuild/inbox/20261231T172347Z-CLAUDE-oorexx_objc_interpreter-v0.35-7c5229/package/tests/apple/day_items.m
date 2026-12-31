#import <Foundation/Foundation.h>
typedef NS_ENUM(NSInteger, Kind) { KindA, KindB };
@interface Item : NSObject <NSCopying, NSSecureCoding> @property (nonatomic, copy) NSString *name; @property (nonatomic) double price; @property (nonatomic) Kind kind; @end
@implementation Item
+ (BOOL)supportsSecureCoding { return YES; }
- (instancetype)initWithName:(NSString *)n price:(double)p { if (self = [super init]) { _name = [n copy]; _price = p; } return self; }
- (id)copyWithZone:(NSZone *)z { Item *i = [[[self class] allocWithZone:z] init]; i->_name = [_name copyWithZone:z]; i->_price = _price; return i; }
- (void)encodeWithCoder:(NSCoder *)c { [c encodeObject:_name forKey:@"n"]; [c encodeDouble:_price forKey:@"p"]; }
- (instancetype)initWithCoder:(NSCoder *)c { if ((self = [super init])) { _name = [c decodeObjectOfClass:[NSString class] forKey:@"n"]; _price = [c decodeDoubleForKey:@"p"]; } return self; }
- (BOOL)isEqual:(id)o { if (o == self) return YES; if (![o isKindOfClass:[Item class]]) return NO; Item *i = o; return (_name == i.name || [_name isEqualToString:i.name]) && _price == i.price; }
- (NSUInteger)hash { return _name.hash ^ (NSUInteger)_price; }
- (NSString *)description { return [NSString stringWithFormat:@"<%@: %.2f>", _name, _price]; }
@end
int main(void) { @autoreleasepool {
 NSArray *l = @[[[Item alloc] initWithName:@"tea" price:2.5], [[Item alloc] initWithName:@"milk" price:1.25], [[Item alloc] initWithName:@"tea" price:4]];
 NSMutableDictionary<NSString *, NSMutableArray *> *by = [NSMutableDictionary new]; for (Item *i in l) { NSMutableArray *a = by[i.name]; if (!a) { a = [NSMutableArray new]; by[i.name] = a; } [a addObject:i]; }
 for (NSString *k in [[by allKeys] sortedArrayUsingSelector:@selector(compare:)]) printf("%s %lu\n", k.UTF8String, (unsigned long)by[k].count);
 NSArray *s = [l sortedArrayUsingComparator:^NSComparisonResult(Item *a, Item *b) { return a.price < b.price ? NSOrderedAscending : a.price > b.price ? NSOrderedDescending : NSOrderedSame; }]; NSLog(@"%@", s);
 NSArray *f = [l filteredArrayUsingPredicate:[NSPredicate predicateWithFormat:@"price > %f AND name BEGINSWITH[c] %@", 2.0, @"T"]]; printf("%lu\n", (unsigned long)f.count);
 NSError *e = nil; NSData *d = [NSKeyedArchiver archivedDataWithRootObject:l requiringSecureCoding:YES error:&e]; NSArray *b = [NSKeyedUnarchiver unarchivedObjectOfClasses:[NSSet setWithObjects:[NSArray class], [Item class], nil] fromData:d error:&e]; printf("%d\n", [b isEqual:l]);
 NSData *j = [NSJSONSerialization dataWithJSONObject:@{@"a": @1, @"b": @[@"x", @YES]} options:NSJSONWritingSortedKeys error:&e]; id o = [NSJSONSerialization JSONObjectWithData:j options:0 error:&e]; if (!o) { NSLog(@"%@", e); return 1; } printf("%s\n", [[NSString alloc] initWithData:j encoding:NSUTF8StringEncoding].UTF8String);
 NSMutableString *m = [NSMutableString string]; [@"a b c" enumerateSubstringsInRange:NSMakeRange(0, 5) options:NSStringEnumerationByWords usingBlock:^(NSString *w, NSRange r, NSRange er, BOOL *stop) { [m appendString:w]; }]; printf("%s\n", m.UTF8String);
 NSRange r = [@"hello" rangeOfString:@"z"]; if (r.location == NSNotFound) printf("none\n"); for (NSUInteger i = l.count; i-- > 0;) printf("%lu", (unsigned long)i); printf("\n"); for (NSInteger i = (NSInteger)l.count - 1; i >= 0; i--) printf("%ld", (long)i); printf("\n");
 [by enumerateKeysAndObjectsUsingBlock:^(id k, id v, BOOL *stop) { if ([k isEqual:@"milk"]) *stop = YES; }]; double total = 0; for (Item *i in [NSSet setWithArray:l]) total += i.price; printf("%g\n", total);
 NSUInteger sum = 0; for (id k in by) sum += by[k].count; printf("%lu\n", (unsigned long)sum);
 for (id k in by) printf("%s;", [k UTF8String]); printf("\n");
 } return 0; }
