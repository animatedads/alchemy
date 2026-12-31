#import <Foundation/Foundation.h>
#import <objc/runtime.h>
static void late(id s, SEL c) { printf("late\n"); }
@interface A : NSObject <NSCoding> { @public int _hid; int _seen; } @property int a, b; @property (nonatomic) int num; @end
@implementation A
+ (NSSet *)keyPathsForValuesAffectingValueForKey:(NSString *)k { if ([k isEqual:@"sum"]) return [NSSet setWithObjects:@"a", @"b", nil]; return [super keyPathsForValuesAffectingValueForKey:k]; }
- (int)sum { return self.a + self.b; }
+ (NSSet *)keyPathsForValuesAffectingDiff { return [NSSet setWithObject:@"a"]; }
- (int)diff { return self.a - self.b; }
+ (BOOL)accessInstanceVariablesDirectly { return NO; }
- (id)valueForUndefinedKey:(NSString *)k { return [@"none:" stringByAppendingString:k]; }
- (void)setValue:(id)v forUndefinedKey:(NSString *)k { printf("undefined %s\n", k.UTF8String); }
- (void)setNilValueForKey:(NSString *)k { printf("nil for %s\n", k.UTF8String); }
- (BOOL)validateNum:(id *)v error:(NSError **)e { return [*v intValue] < 10; }
+ (BOOL)resolveClassMethod:(SEL)s { if (s == @selector(lateOne)) { class_addMethod(object_getClass(self), s, (IMP)late, "v@:"); return YES; } return [super resolveClassMethod:s]; }
- (void)encodeWithCoder:(NSCoder *)c { [c encodeInt:self.a forKey:@"a"]; }
- (id)initWithCoder:(NSCoder *)c { if ((self = [super init])) self.a = [c decodeIntForKey:@"a"]; return self; }
- (id)awakeAfterUsingCoder:(NSCoder *)c { printf("awake\n"); return self; }
- (id)replacementObjectForCoder:(NSCoder *)c { printf("replacement\n"); return self; }
@end
@interface W : NSObject @end
@implementation W
- (void)observeValueForKeyPath:(NSString *)k ofObject:(id)o change:(NSDictionary *)c context:(void *)x { printf("%s %s\n", k.UTF8String, [[c[@"new"] description] UTF8String]); }
@end
@interface A (L) + (void)lateOne; @end
int main(void) { @autoreleasepool {
 A *x = [A new]; W *w = [W new];
 [x addObserver:w forKeyPath:@"sum" options:1 context:0]; x.a = 1; x.b = 2; [x removeObserver:w forKeyPath:@"sum"];
 [x addObserver:w forKeyPath:@"diff" options:1 context:0]; x.a = 7; x.b = 2; [x removeObserver:w forKeyPath:@"diff"];
 printf("%s\n", [[x valueForKey:@"hid"] UTF8String]); [x setValue:@1 forKey:@"hid"]; [x setValue:nil forKey:@"num"];
 id v = @20; printf("%d\n", [x validateValue:&v forKey:@"num" error:NULL]);
 printf("%lu %lu\n", [A keyPathsForValuesAffectingValueForKey:@"diff"].count, [NSObject keyPathsForValuesAffectingValueForKey:@"q"].count);
 [A lateOne];
 NSData *d = [NSKeyedArchiver archivedDataWithRootObject:x]; A *y = [NSKeyedUnarchiver unarchiveObjectWithData:d]; printf("%d\n", y.a);
} return 0; }
