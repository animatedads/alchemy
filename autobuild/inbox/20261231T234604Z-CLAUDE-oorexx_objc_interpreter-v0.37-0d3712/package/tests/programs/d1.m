// refuse DEADLOCK
#import <Foundation/Foundation.h>
int main(void) { NSTask *t = [NSTask new]; NSPipe *in = [NSPipe pipe], *out = [NSPipe pipe]; t.launchPath = @"/usr/bin/sort"; t.standardInput = in; t.standardOutput = out; [t launch]; [in.fileHandleForWriting writeData:[NSData dataWithBytes:"a\n" length:2]];
 NSData *d = [out.fileHandleForReading readDataToEndOfFile];
 printf("%d\n", (int)d.length); return 0; }
