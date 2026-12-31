#import <Foundation/Foundation.h>
typedef NS_ERROR_ENUM(AccountErrorDomain, AccountError) { AccountErrorFunds = 100, AccountErrorAmount };
typedef void (^Done)(BOOL ok, NSError * _Nullable error);
extern NSString * const AccountErrorDomain;
@interface Account : NSObject
@property (readonly) long cents;
- (void)move:(long)cents to:(Account *)to done:(Done)done;
@end
@interface Account (Text) - (NSString *)money; @end
