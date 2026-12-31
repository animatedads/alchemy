#import <Foundation/Foundation.h>
#ifdef DEBUG
#define DLog(fmt, ...) NSLog(@"%s " fmt, __func__, ##__VA_ARGS__)
#else
#define DLog(...) do {} while (0)
#endif
#define Log(fmt, ...) [Logger.shared line:[NSString stringWithFormat:fmt, ##__VA_ARGS__] file:__FILE__]
@interface Logger : NSObject
@property (class, readonly) Logger *shared;
@property (nonatomic, readonly) NSUInteger lines;
- (void)line:(NSString *)s file:(const char *)f;
@end
