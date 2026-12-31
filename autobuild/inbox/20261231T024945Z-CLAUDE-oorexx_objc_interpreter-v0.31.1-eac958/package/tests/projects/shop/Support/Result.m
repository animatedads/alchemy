#import "Result.h"
@interface Result () @property (nonatomic, readwrite, strong) id value; @property (nonatomic, readwrite, strong) NSError *error; @end
@implementation Result
+ (instancetype)ok:(id)v { Result *r = [self new]; r.value = v; return r; } + (instancetype)fail:(NSInteger)c :(NSString *)w { Result *r = [self new]; r.error = [NSError errorWithDomain:@"Shop" code:c userInfo:@{ NSLocalizedDescriptionKey: w }]; return r; }
- (Result *)then:(Result *(^)(id))f { return self.error ? self : f(self.value); } - (void)match:(void (^)(id))ok or:(void (^)(NSError *))bad { self.error ? bad(self.error) : ok(self.value); }
@end
