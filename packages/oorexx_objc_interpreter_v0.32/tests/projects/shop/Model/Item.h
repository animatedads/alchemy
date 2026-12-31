#import "../Support/Prefix.pch"
typedef NS_ENUM(NSInteger, ItemKind) { ItemKindBook, ItemKindFood, ItemKindOther = 10 };
FOUNDATION_EXPORT NSString *NSStringFromItemKind(ItemKind k);
@interface Item : NSObject <NSCopying> @property (nonatomic, readonly, copy) NSString *sku; @property (nonatomic, readonly) NSDecimalNumber *price; @property (nonatomic, readonly) ItemKind kind; - (instancetype)initWithSKU:(NSString *)s price:(NSString *)p kind:(ItemKind)k; @end
@interface Basket : NSObject <NSFastEnumeration> @property (nonatomic, readonly) NSUInteger count; - (void)add:(Item *)i times:(NSUInteger)n; - (NSNumber *)objectForKeyedSubscript:(Item *)i; - (void)setObject:(NSNumber *)n forKeyedSubscript:(Item *)i; @end
