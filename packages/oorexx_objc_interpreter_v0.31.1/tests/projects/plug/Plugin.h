#import <Foundation/Foundation.h>
@protocol Plugin <NSObject>
+ (NSString *)key;
- (id)run:(id)input;
@optional
- (void)configure:(NSDictionary *)d;
@end
@interface Registry : NSObject
+ (void)add:(Class<Plugin>)c;
+ (id<Plugin>)make:(NSString *)key with:(nullable NSDictionary *)d;
+ (NSArray<NSString *> *)keys;
@end
#define REGISTER_PLUGIN + (void)load { [Registry add:self]; }
