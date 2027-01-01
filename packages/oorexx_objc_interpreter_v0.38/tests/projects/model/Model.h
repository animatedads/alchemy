#import <Foundation/Foundation.h>
@protocol JSONModel <NSObject>
- (nullable instancetype)initWithJSON:(NSDictionary *)d error:(NSError **)e;
- (NSDictionary *)json;
@end
FOUNDATION_EXTERN NSString *const ModelErrorDomain;
typedef NS_ENUM(NSInteger, ModelErrorCode) { ModelErrorMissing = 1, ModelErrorType };
NS_INLINE id _Nullable ModelNeed(NSDictionary *d, NSString *k, Class c, NSError **e) {
  id v = d[k]; if ([v isKindOfClass:c]) return v;
  if (e) *e = [NSError errorWithDomain:ModelErrorDomain code:v ? ModelErrorType : ModelErrorMissing userInfo:@{NSLocalizedDescriptionKey: k}];
  return nil;
}
