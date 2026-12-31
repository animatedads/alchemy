// expect READABILITY_LEFT 4
#import <Foundation/Foundation.h>
int main(void) { @autoreleasepool { NSPipe *p = [NSPipe pipe]; p.fileHandleForReading.readabilityHandler = ^(NSFileHandle *h) { [h availableData]; }; [p.fileHandleForWriting closeFile];
[[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:1]]; } return 0; }
