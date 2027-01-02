#import "Entity.h"
NS_ASSUME_NONNULL_BEGIN
typedef void (^Listener)(NSString *line);
@interface World : NSObject
@property (nonatomic, readonly) grid_t *map;
@property (nonatomic, readonly, nullable) Hero *hero;
@property (nonatomic, copy, nullable) Listener listener;
@property (nonatomic, readonly) NSUInteger turn;
- (nullable instancetype)initWithRows:(NSArray<NSString *> *)rows seed:(uint32_t)seed error:(NSError *__autoreleasing _Nullable *_Nullable)error;
- (int)roll:(int)sides;
- (void)tell:(NSString *)format, ... NS_FORMAT_FUNCTION(1, 2);
- (nullable Entity *)entityAt:(point_t)p;
- (nullable Item *)pickUpAt:(point_t)p;
- (BOOL)tick;
@property (nonatomic, readonly) NSArray<Entity *> *living;
@end
NS_ASSUME_NONNULL_END
