#import <Foundation/Foundation.h>
#define LOUD(s) [(s) uppercaseString]
NS_ASSUME_NONNULL_BEGIN
extern NSString *const AnimalDidSpeak;
@class Owner;
@interface Animal : NSObject
@property (nonatomic, copy) NSString *name;
@property (nonatomic, weak, nullable) Owner *owner;
- (instancetype)initWithName:(NSString *)name;
- (NSString *)speak;
+ (NSInteger)count;
@end
NS_ASSUME_NONNULL_END
