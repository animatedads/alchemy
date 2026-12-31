// Apple: NSUserDefaultsDidChangeNotification is posted when the current process changes a value; a default
// can be observed, and a removal is one change.  Compiled GNUstep posts nothing in the judge's sandbox.
#import <Foundation/Foundation.h>
@interface O : NSObject { @public int n; } - (void)told: (NSNotification *)x; @end
@implementation O
- (void)observeValueForKeyPath: (NSString *)k ofObject: (id)x change: (NSDictionary *)c context: (void *)p { id v = [c objectForKey: NSKeyValueChangeNewKey]; printf("seen %d\n", v == [NSNull null]); }
- (void)told: (NSNotification *)x { n++; printf("told %s %d\n", [[x name] UTF8String], [[x object] isKindOfClass: [NSUserDefaults class]]); } @end
int main(void) {
  @autoreleasepool {
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
    [d removeObjectForKey: @"ocA"];
    O *o = [O new];
    [[NSNotificationCenter defaultCenter] addObserver: o selector: @selector(told:) name: NSUserDefaultsDidChangeNotification object: nil];
    [d addObserver: o forKeyPath: @"ocA" options: NSKeyValueObservingOptionNew context: NULL];
    [d setBool: YES forKey: @"ocA"]; printf("%d\n", o->n);
    [d setInteger: 34 forKey: @"ocA"]; printf("%d\n", o->n);
    [d setObject: @"s" forKey: @"ocA"]; printf("%d\n", o->n);
    [d setObject: nil forKey: @"ocA"]; printf("%d\n", o->n);
    [d setValue: @"t" forKey: @"ocA"]; printf("%d\n", o->n);
    [d removeObjectForKey: @"ocA"]; printf("%d\n", o->n);
    [d removeObserver: o forKeyPath: @"ocA"];
    [[NSNotificationCenter defaultCenter] removeObserver: o];
  }
  return 0;
}
