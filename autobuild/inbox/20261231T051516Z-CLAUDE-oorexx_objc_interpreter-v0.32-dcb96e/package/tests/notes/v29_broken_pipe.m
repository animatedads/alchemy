// expect BROKEN_PIPE 4
#import <Foundation/Foundation.h>
int main(void) { @autoreleasepool { NSPipe *q = [NSPipe pipe]; [q.fileHandleForReading closeFile];
@try { [q.fileHandleForWriting writeData:[NSData dataWithBytes:"a" length:1]]; } @catch (NSException *e) { } } return 0; }
