#import "Prefix.pch"
@interface Result<__covariant T> : NSObject
@property (nonatomic, readonly, strong) T value; @property (nonatomic, readonly, strong) NSError *error;
+ (instancetype)ok:(T)v; + (instancetype)fail:(NSInteger)code :(NSString *)why;
- (Result *)then:(Result *(^)(T v))f; - (void)match:(void (^)(T v))ok or:(void (^)(NSError *e))bad;
@end
