#import "Animal.h"
#import "Owner.h"
NSString *const AnimalDidSpeak = @"AnimalDidSpeak";
static NSInteger count = 0;
#define LIMIT 3
static NSString *helper(NSString *s) { return [s stringByAppendingFormat:@"/%d", LIMIT]; }
@interface Animal ()
@property (nonatomic) NSInteger told;
@end
@implementation Animal
- (instancetype)initWithName:(NSString *)n { if ((self = [super init])) { _name = [n copy]; count++; } return self; }
- (NSString *)speak { self.told++; [[NSNotificationCenter defaultCenter] postNotificationName:AnimalDidSpeak object:self]; return helper(LOUD(self.name)); }
+ (NSInteger)count { return count; }
@end
