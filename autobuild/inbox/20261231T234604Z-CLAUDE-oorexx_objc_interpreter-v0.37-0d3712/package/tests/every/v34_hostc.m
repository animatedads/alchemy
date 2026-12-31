#import <Foundation/Foundation.h>
int main(void) {
  @autoreleasepool {
    printf("%d\n", [NSHost isHostCacheEnabled]);
    [NSHost setHostCacheEnabled: NO];
    printf("%d\n", [NSHost isHostCacheEnabled]);
    [NSHost flushHostCache];
    [NSHost setHostCacheEnabled: YES];
    printf("%d\n", [NSHost isHostCacheEnabled]);
  }
  return 0;
}
