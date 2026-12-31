#import "../Model/Item.h"
#import "../Support/Result.h"
@class Checkout;
@protocol CheckoutDelegate <NSObject> @optional - (void)checkout:(Checkout *)c didApply:(NSString *)rule amount:(NSDecimalNumber *)d; @end
typedef void (^CheckoutDone)(Result<NSString *> *r);
@interface Checkout : NSObject @property (nonatomic, weak) id<CheckoutDelegate> delegate; - (instancetype)initWithBasket:(Basket *)b stock:(NSDictionary<NSString *, NSNumber *> *)s; - (void)pay:(NSString *)cash done:(CheckoutDone)done; @end
