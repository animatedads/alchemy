#import <Foundation/Foundation.h>
NS_ASSUME_NONNULL_BEGIN
@interface LRU<__covariant K, V> : NSObject
@property (nonatomic, readonly) NSUInteger count;
@property (nonatomic, copy, nullable) void (^evicted)(K key, V value);
- (instancetype)initWithCapacity:(NSUInteger)n NS_DESIGNATED_INITIALIZER;
- (instancetype)init NS_UNAVAILABLE;
- (nullable V)objectForKeyedSubscript:(K)key;
- (void)setObject:(nullable V)obj forKeyedSubscript:(K<NSCopying>)key;
@end
NS_ASSUME_NONNULL_END
