#import "../Model/Item.h"
@protocol Rule <NSObject> @property (nonatomic, readonly) NSString *title; - (nullable NSDecimalNumber *)discountOn:(Basket *)b total:(NSDecimalNumber *)t; @end
@interface RuleBook : NSObject + (void)registerRule:(Class<Rule>)c; + (NSArray<id<Rule>> *)rules; @end
