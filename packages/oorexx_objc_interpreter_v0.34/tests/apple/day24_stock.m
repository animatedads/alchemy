//
//  Inventory.m
//  Stock
//
#import <Foundation/Foundation.h>
#include <dispatch/dispatch.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, SKCategory) {
    SKCategoryUnknown = -1,
    SKCategoryFood,
    SKCategoryTools,
    SKCategoryBooks,
};

FOUNDATION_EXPORT NSString * const SKErrorDomain;
NSString * const SKErrorDomain = @"com.example.stock";

typedef NS_ERROR_ENUM(SKErrorDomain, SKErrorCode) { SKErrorMissingField = 100, SKErrorBadValue };

@interface SKItem : NSObject <NSCopying, NSSecureCoding>
@property (nonatomic, copy, readonly) NSString *sku;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, assign) NSUInteger quantity;
@property (nonatomic, strong) NSDecimalNumber *price;
@property (nonatomic, assign) SKCategory category;
@property (nonatomic, readonly) NSDecimalNumber *value;
@property (nonatomic, copy, nullable) NSDate *expires;
- (instancetype)initWithSKU:(NSString *)sku title:(NSString *)title NS_DESIGNATED_INITIALIZER;
- (nullable instancetype)initWithDictionary:(NSDictionary<NSString *, id> *)dict error:(NSError * _Nullable * _Nullable)error;
- (instancetype)init NS_UNAVAILABLE;
@end

@implementation SKItem

+ (BOOL)supportsSecureCoding { return YES; }

- (instancetype)initWithSKU:(NSString *)sku title:(NSString *)title {
    NSParameterAssert(sku.length > 0);
    self = [super init];
    if (self) {
        _sku = [sku copy];
        _title = [title copy];
        _price = [NSDecimalNumber zero];
        _category = SKCategoryUnknown;
    }
    return self;
}

- (nullable instancetype)initWithDictionary:(NSDictionary<NSString *, id> *)dict error:(NSError * _Nullable * _Nullable)error {
    static NSArray<NSString *> *required;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{ required = @[ @"sku", @"title", @"price" ]; });
    for (NSString *key in required) {
        if (!dict[key] || dict[key] == [NSNull null]) {
            if (error) {
                *error = [NSError errorWithDomain:SKErrorDomain
                                             code:SKErrorMissingField
                                         userInfo:@{ NSLocalizedDescriptionKey : [NSString stringWithFormat:@"Field “%@” is missing", key],
                                                     @"key" : key }];
            }
            return nil;
        }
    }
    self = [self initWithSKU:dict[@"sku"] title:dict[@"title"]];
    if (self) {
        id p = dict[@"price"];
        _price = [p isKindOfClass:[NSString class]] ? [NSDecimalNumber decimalNumberWithString:p] : [NSDecimalNumber decimalNumberWithDecimal:[p decimalValue]];
        if ([_price isEqualToNumber:[NSDecimalNumber notANumber]]) {
            if (error) *error = [NSError errorWithDomain:SKErrorDomain code:SKErrorBadValue userInfo:nil];
            return nil;
        }
        _quantity = [dict[@"qty"] unsignedIntegerValue];
        _category = [dict[@"cat"] ?: @(SKCategoryUnknown) integerValue];
    }
    return self;
}

- (NSDecimalNumber *)value {
    return [self.price decimalNumberByMultiplyingBy:[NSDecimalNumber decimalNumberWithMantissa:self.quantity exponent:0 isNegative:NO]];
}

#pragma mark - NSCopying

- (id)copyWithZone:(nullable NSZone *)zone {
    SKItem *copy = [[[self class] allocWithZone:zone] initWithSKU:self.sku title:self.title];
    copy.quantity = self.quantity;
    copy.price = self.price;
    copy.category = self.category;
    copy.expires = self.expires;
    return copy;
}

#pragma mark - NSSecureCoding

- (void)encodeWithCoder:(NSCoder *)coder {
    [coder encodeObject:self.sku forKey:NSStringFromSelector(@selector(sku))];
    [coder encodeObject:self.title forKey:NSStringFromSelector(@selector(title))];
    [coder encodeInteger:(NSInteger)self.quantity forKey:NSStringFromSelector(@selector(quantity))];
    [coder encodeObject:self.price forKey:NSStringFromSelector(@selector(price))];
    [coder encodeInteger:self.category forKey:NSStringFromSelector(@selector(category))];
}

- (nullable instancetype)initWithCoder:(NSCoder *)coder {
    NSString *sku = [coder decodeObjectOfClass:[NSString class] forKey:NSStringFromSelector(@selector(sku))];
    NSString *title = [coder decodeObjectOfClass:[NSString class] forKey:NSStringFromSelector(@selector(title))];
    if ((self = [self initWithSKU:sku title:title])) {
        _quantity = (NSUInteger)[coder decodeIntegerForKey:NSStringFromSelector(@selector(quantity))];
        _price = [coder decodeObjectOfClass:[NSDecimalNumber class] forKey:NSStringFromSelector(@selector(price))];
        _category = [coder decodeIntegerForKey:NSStringFromSelector(@selector(category))];
    }
    return self;
}

#pragma mark - Equality

- (BOOL)isEqual:(id)object {
    if (self == object) { return YES; }
    if (![object isKindOfClass:[SKItem class]]) { return NO; }
    return [self isEqualToItem:(SKItem *)object];
}
- (BOOL)isEqualToItem:(SKItem *)item { return [self.sku isEqualToString:item.sku]; }
- (NSUInteger)hash { return self.sku.hash; }
- (NSString *)description { return [NSString stringWithFormat:@"%@ ×%lu @ %@", self.title, (unsigned long)self.quantity, self.price]; }

@end

@interface SKStore : NSObject <NSFastEnumeration>
@property (nonatomic, readonly) NSUInteger count;
- (BOOL)addItem:(SKItem *)item;
- (nullable SKItem *)objectForKeyedSubscript:(NSString *)sku;
- (NSDictionary<NSNumber *, NSArray<SKItem *> *> *)itemsByCategory;
@end

@implementation SKStore {
    NSMutableDictionary<NSString *, SKItem *> *_items;
    NSMutableArray<NSString *> *_order;
}
- (instancetype)init {
    if (self = [super init]) { _items = [NSMutableDictionary dictionary]; _order = [NSMutableArray array]; }
    return self;
}
- (NSUInteger)count { return _items.count; }
- (BOOL)addItem:(SKItem *)item {
    SKItem *old = _items[item.sku];
    if (old) { old.quantity += item.quantity; return NO; }
    _items[item.sku] = [item copy];
    [_order addObject:item.sku];
    return YES;
}
- (nullable SKItem *)objectForKeyedSubscript:(NSString *)sku { return _items[sku]; }
- (NSUInteger)countByEnumeratingWithState:(NSFastEnumerationState *)state objects:(id __unsafe_unretained _Nullable [_Nonnull])buffer count:(NSUInteger)len {
    NSUInteger n = 0;
    if (state->state == 0) { state->mutationsPtr = &state->extra[0]; state->extra[1] = 0; state->state = 1; }
    NSUInteger i = state->extra[1];
    for (; i < _order.count && n < len; i++) buffer[n++] = _items[_order[i]];
    state->extra[1] = i; state->itemsPtr = buffer;
    return n;
}
- (NSDictionary<NSNumber *, NSArray<SKItem *> *> *)itemsByCategory {
    NSMutableDictionary<NSNumber *, NSMutableArray *> *result = [NSMutableDictionary new];
    for (SKItem *item in self) {
        NSNumber *key = @(item.category);
        if (!result[key]) result[key] = [NSMutableArray new];
        [result[key] addObject:item];
    }
    return result;
}
@end

NS_ASSUME_NONNULL_END

static NSString *SKCategoryName(SKCategory c) {
    switch (c) {
        case SKCategoryFood: return @"Food";
        case SKCategoryTools: return @"Tools";
        case SKCategoryBooks: return @"Books";
        case SKCategoryUnknown:
        default: return @"?";
    }
}

int main(int argc, const char * argv[]) {
    @autoreleasepool {
        NSString *json = @"["
            "{\"sku\":\"A1\",\"title\":\"Apples\",\"price\":\"0.35\",\"qty\":120,\"cat\":0},"
            "{\"sku\":\"T7\",\"title\":\"Hammer\",\"price\":12.5,\"qty\":4,\"cat\":1},"
            "{\"sku\":\"B2\",\"title\":\"Cookbook\",\"price\":\"19.99\",\"qty\":3,\"cat\":2},"
            "{\"sku\":\"X9\",\"title\":\"Mystery\",\"price\":null},"
            "{\"sku\":\"A1\",\"title\":\"Apples\",\"price\":\"0.35\",\"qty\":30,\"cat\":0},"
            "{\"sku\":\"Z0\",\"title\":\"Odd\",\"price\":\"abc\"}]";
        NSError *error = nil;
        NSArray *raw = [NSJSONSerialization JSONObjectWithData:[json dataUsingEncoding:NSUTF8StringEncoding] options:kNilOptions error:&error];
        if (!raw) { NSLog(@"%@", error); return EXIT_FAILURE; }

        SKStore *store = [[SKStore alloc] init];
        for (NSDictionary *d in raw) {
            NSError *itemError = nil;
            SKItem *item = [[SKItem alloc] initWithDictionary:d error:&itemError];
            if (item == nil) { printf("skipped: %s (%ld)\n", itemError.userInfo[NSLocalizedDescriptionKey] ? itemError.localizedDescription.UTF8String : "-", (long)itemError.code); continue; }
            if (![store addItem:item]) printf("merged %s\n", item.sku.UTF8String);
        }
        NSNumberFormatter *money = [[NSNumberFormatter alloc] init];
        money.numberStyle = NSNumberFormatterCurrencyStyle;
        money.locale = [NSLocale localeWithLocaleIdentifier:@"en_GB"];

        NSDictionary *groups = [store itemsByCategory];
        for (NSNumber *key in [groups.allKeys sortedArrayUsingSelector:@selector(compare:)]) {
            NSArray<SKItem *> *items = groups[key];
            NSDecimalNumber *sum = [items valueForKeyPath:@"@sum.value"];
            printf("%-6s %2lu %10s\n", SKCategoryName(key.integerValue).UTF8String, (unsigned long)items.count, [money stringFromNumber:sum].UTF8String);
        }
        NSArray<SKItem *> *all = [[groups.allValues valueForKeyPath:@"@unionOfArrays.self"] sortedArrayUsingDescriptors:@[
            [NSSortDescriptor sortDescriptorWithKey:@"value" ascending:NO], [NSSortDescriptor sortDescriptorWithKey:@"title" ascending:YES selector:@selector(localizedStandardCompare:)] ]];
        [all enumerateObjectsUsingBlock:^(SKItem *obj, NSUInteger idx, BOOL *stop) { printf("%lu. %s\n", (unsigned long)idx + 1, obj.description.UTF8String); if (idx == 1) *stop = YES; }];

        NSData *data = [NSKeyedArchiver archivedDataWithRootObject:all requiringSecureCoding:YES error:&error];
        NSSet *classes = [NSSet setWithObjects:[NSArray class], [SKItem class], nil];
        NSArray *back = [NSKeyedUnarchiver unarchivedObjectOfClasses:classes fromData:data error:&error];
        printf("%s %d\n", [back isEqualToArray:all] ? "same" : "different", [[back.firstObject price] isEqual:[all.firstObject price]]);
        printf("%s\n", store[@"T7"].description.UTF8String);
        printf("%s\n", store[@"nope"] ? "there" : "absent");
    }
    return EXIT_SUCCESS;
}
