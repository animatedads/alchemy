// NSUserDefaults of a suite: one table for each name, apart from the standard ones; alloc init is the standard ones. By Apple's documentation; GNUstep has no initWithSuiteName:
#import <Foundation/Foundation.h>
@interface Prefs : NSUserDefaults @property (nonatomic) BOOL dark; @end
@implementation Prefs - (BOOL)dark { return [self boolForKey:@"dark"]; } - (void)setDark:(BOOL)d { [self setBool:d forKey:@"dark"]; } @end
int main(void) { @autoreleasepool { NSUserDefaults *s = [[NSUserDefaults alloc] initWithSuiteName:@"group.a"], *t = [[NSUserDefaults alloc] initWithSuiteName:@"group.a"], *u = [[NSUserDefaults alloc] initWithSuiteName:@"group.b"], *d = [NSUserDefaults standardUserDefaults];
  [s setObject:@"x" forKey:@"k"]; printf("%s %s %s\n", [[t stringForKey:@"k"] UTF8String], [[u stringForKey:@"k"] ?: @"-" UTF8String], [[d stringForKey:@"k"] ?: @"-" UTF8String]);
  Prefs *p = [[Prefs alloc] init]; p.dark = YES; printf("%d %d\n", [d boolForKey:@"dark"], p.dark); [d removeObjectForKey:@"dark"]; printf("%d\n", p.dark); } return 0; }
