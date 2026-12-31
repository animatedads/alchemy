#import <Foundation/Foundation.h>
int main(void) { if (@available(macOS 10.15.1, iOS 13.0, *)) puts("new"); else puts("old");
  if (__builtin_available(macOS 99, *)) puts("99"); else puts("not yet"); if (@available(iOS 99, *)) puts("no iOS here");
  @autoreleasepool { NSString *s = NSLocalizedString(@"Hi", @"c"); NSLog(@"%@ %@", s, NSLocalizedStringFromTable(@"Q", @"T", nil)); }
  return 0; }
