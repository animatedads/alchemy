#import <Foundation/Foundation.h>
typedef NS_CLOSED_ENUM(NSInteger, Cl) { ClA, ClB }; typedef NS_ERROR_ENUM(ErrDom, Er) { ErA = 3 }; extern NSString *const ErrDom; NSString *const ErrDom = @"d";
int main(void) { printf("%ld %ld\n", (long)ClB, (long)ErA);
return 0; }
