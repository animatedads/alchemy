#import <Foundation/Foundation.h>
@protocol Speaks <NSObject>
- (NSString *)speak;
@optional
- (void)whisper;
@end
@interface Animal : NSObject <Speaks> {
  int _legs;
}
@property (nonatomic, copy) NSString *name;
@property (nonatomic, readonly) int legs;
- (instancetype)initWithName:(NSString *)name legs:(int)legs;
+ (int)made;
@end
static int count = 0;
@implementation Animal
@synthesize legs = _legs;
- (instancetype)initWithName:(NSString *)name legs:(int)legs {
  self = [super init];
  if (self) { _name = [name copy]; _legs = legs; count++; }
  return self;
}
+ (int)made { return count; }
- (NSString *)speak { return @"..."; }
- (NSString *)description { return [NSString stringWithFormat:@"%@ the %@ (%d) says %@", self.name, NSStringFromClass([self class]), self.legs, [self speak]]; }
- (void)dealloc { NSLog(@"bye %@", _name); }
@end
@interface Dog : Animal
@end
@implementation Dog
- (NSString *)speak { return [[super speak] stringByAppendingString:@"Woof"]; }
@end
@interface Animal (Loud)
- (NSString *)shout;
@end
@implementation Animal (Loud)
- (NSString *)shout { return [[self speak] uppercaseString]; }
@end
int main(void) {
  @autoreleasepool {
    Animal *a = [[Animal alloc] initWithName:@"Thing" legs:3];
    Dog *d = [[Dog alloc] initWithName:@"Rex" legs:4];
    NSArray *all = @[a, d];
    for (Animal *x in all) printf("%s\n", [[x description] UTF8String]);
    printf("%s %d\n", [[d shout] UTF8String], [Animal made]);
    printf("%d %d %d %d\n", [d isKindOfClass:[Animal class]], [a isMemberOfClass:[Dog class]], [d respondsToSelector:@selector(shout)], [d respondsToSelector:@selector(whisper)]);
    printf("%d %d\n", [Dog conformsToProtocol:@protocol(Speaks)], [d conformsToProtocol:@protocol(Speaks)]);
    SEL s = @selector(speak);
    printf("%s %s\n", [[d performSelector:s] UTF8String], [NSStringFromSelector(s) UTF8String]);
    [d setValue:@"Max" forKey:@"name"];
    printf("%s %d\n", [[d valueForKey:@"name"] UTF8String], [[d valueForKey:@"legs"] intValue]);
  }
  printf("done\n");
  return 0;
}
