#import "Prefix.h"
@class Supplier;
typedef enum { ProductStateActive = 1, ProductStateDiscontinued = 1 << 1, ProductStateOnOrder = 1 << 2 } ProductState;
extern NSString * const ProductStockDidChangeNotification;
extern NSString *const ProductOldLevelKey;
@protocol Priced <NSObject>
- (money_t)price;
@optional
- (unsigned)discountInBasisPoints;
@end
@interface Product : NSObject <Priced, NSCopying> {
@private
    NSString *_sku; money_t _price; NSInteger _level; Supplier *_supplier;
@protected
    unsigned state;
@package
    int touched;
}
@property (nonatomic, copy, readonly) NSString *sku;
@property (nonatomic, assign) NSInteger level;
@property (nonatomic, assign) Supplier *supplier;
@property (nonatomic, readonly, getter=isActive) BOOL active;
- (id)initWithSKU:(NSString *)sku price:(money_t)price;
- (NSComparisonResult)compare:(Product *)other;
@end
@interface Perishable : Product { NSDate *_bestBefore; }
@property (nonatomic, retain) NSDate *bestBefore;
@end
