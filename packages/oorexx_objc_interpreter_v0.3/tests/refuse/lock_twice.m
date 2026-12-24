// expect DEADLOCK 5
#import <Foundation/Foundation.h>
#import <dispatch/dispatch.h>
int main() { @autoreleasepool { NSLock *l = [NSLock new]; [l lock];
  [l lock]; } return 0; }
