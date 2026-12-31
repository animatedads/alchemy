#import "../Core/World.h"
@interface Screen : NSObject
+ (nonnull NSString *)draw:(nonnull World *)w;
@end
@interface World (Debug) @property (nonatomic, readonly, nonnull) NSString *score; @end
