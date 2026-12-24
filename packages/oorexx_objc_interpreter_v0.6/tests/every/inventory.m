#import <Foundation/Foundation.h>
typedef NS_ENUM(NSInteger, Category) { CategoryTool, CategoryToy, CategoryFood };
@interface Item : NSObject <NSCopying>
@property (nonatomic, copy) NSString *name;
@property (nonatomic) Category category;
@property (nonatomic) double price;
@property (nonatomic) NSUInteger stock;
- (instancetype)initWithName:(NSString *)name category:(Category)c price:(double)p stock:(NSUInteger)s;
@end
@implementation Item
- (instancetype)initWithName:(NSString *)name category:(Category)c price:(double)p stock:(NSUInteger)s {
  if ((self = [super init])) { _name = [name copy]; _category = c; _price = p; _stock = s; } return self; }
- (id)copyWithZone:(NSZone *)zone { return [[Item allocWithZone:zone] initWithName:_name category:_category price:_price stock:_stock]; }
- (BOOL)isEqual:(id)o { return [o isKindOfClass:[Item class]] && [[o name] isEqualToString:_name]; }
- (NSUInteger)hash { return _name.hash; }
- (NSString *)description { return [NSString stringWithFormat:@"%@(%.2f x%lu)", _name, _price, (unsigned long)_stock]; }
@end
int main(void) { @autoreleasepool {
  NSMutableArray<Item *> *all = [NSMutableArray array];
  [all addObject:[[Item alloc] initWithName:@"hammer" category:CategoryTool price:12.5 stock:3]];
  [all addObject:[[Item alloc] initWithName:@"robot" category:CategoryToy price:30 stock:0]];
  [all addObject:[[Item alloc] initWithName:@"apple" category:CategoryFood price:0.25 stock:200]];
  NSSortDescriptor *d = [NSSortDescriptor sortDescriptorWithKey:@"price" ascending:NO];
  for (Item *i in [all sortedArrayUsingDescriptors:@[d]]) printf("%s\n", i.description.UTF8String);
  double total = 0; for (Item *i in all) total += i.price * i.stock; printf("%.2f\n", total);
  Item *c = [all[0] copy]; c.stock = 9; printf("%d %lu %lu\n", [c isEqual:all[0]], (unsigned long)all[0].stock, (unsigned long)[all indexOfObject:c]);
  NSArray *in = [all filteredArrayUsingPredicate:[NSPredicate predicateWithBlock:^BOOL(id o, NSDictionary *b) { return [o stock] > 0; }]];
  printf("%s\n", [[in valueForKey:@"name"] componentsJoinedByString:@"/"].UTF8String);
  NSMutableDictionary *by = [NSMutableDictionary dictionary];
  for (Item *i in all) { NSNumber *k = @(i.category); if (!by[k]) by[k] = [NSMutableArray array]; [by[k] addObject:i]; }
  for (NSNumber *k in [by.allKeys sortedArrayUsingSelector:@selector(compare:)]) printf("%d:%s\n", k.intValue, [[by[k] firstObject] name].UTF8String);
} return 0; }