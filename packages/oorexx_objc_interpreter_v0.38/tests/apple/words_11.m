#import <Foundation/Foundation.h>
OS_ASSUME_NONNULL_BEGIN CF_ASSUME_NONNULL_BEGIN CF_ASSUME_NONNULL_END OS_ASSUME_NONNULL_END NS_HEADER_AUDIT_BEGIN(nullability, sendability) NS_HEADER_AUDIT_END(nullability, sendability) typedef NS_OPTIONS(NSUInteger, O) { OA = 1 << 0, OB API_AVAILABLE(macos(11)) = 1 << 1, OC NS_SWIFT_NAME(cc) = 1 << 2 }; typedef struct CF_BOXABLE { int a; } Bx; API_UNAVAILABLE(ios) @interface A : NSObject @end @implementation A @end CF_EXTERN_C_BEGIN int q(void) { return 3; } CF_EXTERN_C_END
int main(void) { O o = OA | OC; printf("%lu %d\n", (unsigned long)o, q());
return 0; }
