#import <Foundation/Foundation.h>
@interface S : NSObject @property (readonly) NSInteger derived; @end
@implementation S
+ (NSSet *)keyPathsForValuesAffectingDerived { return [NSSet setWithObject:@"defaults.size"]; }
- (NSUserDefaults *)defaults { return [NSUserDefaults standardUserDefaults]; }
- (NSInteger)derived { return [self.defaults integerForKey:@"size"] + 10; }
@end
@interface W : NSObject @property int count; @end
@implementation W
- (void)observeValueForKeyPath:(NSString *)k ofObject:(id)o change:(NSDictionary *)c context:(void *)x { self.count++; printf("%s %s %s\n", k.UTF8String, [[c[@"old"] description] UTF8String], [[c[@"new"] description] UTF8String]); }
@end
int main(void) {
  @autoreleasepool {
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults]; S *s = [S new]; W *w = [W new], *v = [W new]; [d registerDefaults:@{@"size": @5}]; [d setInteger:0 forKey:@"size"];
    [d addObserver:w forKeyPath:@"size" options:3 context:NULL]; [d setInteger:1 forKey:@"size"]; [d setInteger:1 forKey:@"size"]; [d setValue:@2 forKey:@"size"]; [d setBool:YES forKey:@"other"]; [d removeObjectForKey:@"size"]; printf("%d\n", w.count); [d removeObserver:w forKeyPath:@"size"];
    [s addObserver:v forKeyPath:@"derived" options:3 context:NULL]; [d setInteger:7 forKey:@"size"]; printf("%d\n", v.count); [s removeObserver:v forKeyPath:@"derived"];
  }
  return 0;
}
