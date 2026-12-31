#include "Plugin.h"
int main(void) { @autoreleasepool {
  NSLog(@"%@", [[Registry keys] componentsJoinedByString:@" "]);
  id x = @"ab"; for (NSString *k in @[@"repeat", @"upper", @"nope"]) { id<Plugin> p = [Registry make:k with:@{@"times": @3}]; if (!p) { NSLog(@"no %@", k); continue; } x = [p run:x]; }
  NSLog(@"%@ %d", x, NSClassFromString(@"Upper") != nil);
} return 0; }
