// expect DEADLOCK 4
#import <Foundation/Foundation.h>
int main(void) { NSPipe *p = [NSPipe pipe]; [p.fileHandleForWriting writeData:[NSData dataWithBytes:"a" length:1]];
 [p.fileHandleForReading readDataToEndOfFile]; return 0; }
