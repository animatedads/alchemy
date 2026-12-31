// expect OBSERVER_LEFT 5
#import <Foundation/Foundation.h>
#import <dispatch/dispatch.h>
int main() { @autoreleasepool { NSMutableArray *a = [NSMutableArray array];
  [[NSNotificationCenter defaultCenter] addObserverForName:@"X" object:nil queue:nil usingBlock:^(NSNotification *n) { [a addObject:n.name]; }]; } return 0; }
