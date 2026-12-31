#import <Foundation/Foundation.h>
#include <stdio.h>
#pragma mark - x
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wunused"
#if __has_feature(objc_arc) && !defined(X)
#define ARC 1
#else
#define ARC 0
#endif
#pragma clang diagnostic pop
#if __has_include(<Foundation/Foundation.h>)
#define HF 1
#endif
extern NSString *const Key; NSString *const Key = @"key"; static NSString *const Other = @"o"; FOUNDATION_EXPORT int thing; int thing = 3; NS_ASSUME_NONNULL_BEGIN
static inline NSString *_Nullable opt(NSString *_Nullable s) { return s; }
NS_ASSUME_NONNULL_END
__attribute__((objc_subclassing_restricted)) @interface V : NSObject - (void)old __attribute__((deprecated("x"))); - (void)fmt:(NSString *)f, ... NS_FORMAT_FUNCTION(1,2); @end @implementation V - (void)old { printf("old\n"); } - (void)fmt:(NSString *)f, ... { va_list a; va_start(a, f); NSString *s = [[NSString alloc] initWithFormat:f arguments:a]; va_end(a); printf("%s\n", s.UTF8String); } @end
int main(int argc, const char *argv[]) { @autoreleasepool { V *v = V.new; [v old]; [v fmt:@"%@=%d", Key, thing]; printf("%d %d %s\n", ARC, HF, opt(Other).UTF8String); NSLog(@"%s", __PRETTY_FUNCTION__); (void)argc; (void)argv; id o = v; if ([o isKindOfClass:V.class]) printf("k\n"); do { } while (0); } return EXIT_SUCCESS; }
