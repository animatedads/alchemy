@import Foundation;
#import "grid.h"
NS_ASSUME_NONNULL_BEGIN
@class World, Item;
typedef NS_OPTIONS(NSUInteger, Trait) { TraitNone = 0, TraitHostile = 1 << 0, TraitFlies = 1 << 1, TraitGreedy = 1 << 2 };
typedef NS_ENUM(NSInteger, Outcome) { OutcomeMiss, OutcomeHit, OutcomeKill };
@protocol Actor <NSObject>
- (void)actIn:(World *)world;
@property (nonatomic, readonly) NSInteger speed;
@end
@interface Entity : NSObject <Actor>
@property (nonatomic, readonly, copy) NSString *name;
@property (nonatomic) point_t at;
@property (nonatomic) NSInteger health;
@property (nonatomic, readonly) Trait traits;
@property (nonatomic, readonly) NSArray<Item *> *bag;
@property (nonatomic, weak, nullable) World *world;
@property (nonatomic, readonly, getter=isAlive) BOOL alive;
- (instancetype)initWithName:(NSString *)name health:(NSInteger)h traits:(Trait)t NS_DESIGNATED_INITIALIZER;
- (instancetype)init NS_UNAVAILABLE;
- (Outcome)strike:(Entity *)other;
- (void)take:(Item *)item;
@end
@interface Hero : Entity
@property (nonatomic, strong) NSMutableArray<NSString *> *orders;
@end
@interface Monster : Entity
@end
@interface Item : NSObject
@property (nonatomic, readonly) NSString *title;
@property (nonatomic, readonly) NSInteger power;
+ (instancetype)itemWithTitle:(NSString *)t power:(NSInteger)p;
@end
NS_ASSUME_NONNULL_END
