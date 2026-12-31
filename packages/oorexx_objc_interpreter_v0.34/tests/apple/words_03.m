#import <Foundation/Foundation.h>
typedef NSString *Mode NS_STRING_ENUM; typedef NSString *Mode2 NS_TYPED_EXTENSIBLE_ENUM; typedef NSString *Mode3 NS_TYPED_ENUM; extern Mode const MA; Mode const MA = @"a";
int main(void) { NSLog(@"%@", MA);
return 0; }
