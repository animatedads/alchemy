// expect USE_AFTER_FREE 5
#import <Foundation/Foundation.h>
int main() { NSMutableArray *a = [[NSMutableArray alloc] init];
  [a release];
  return (int)[a count]; }
