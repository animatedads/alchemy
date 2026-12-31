// -fno-objc-arc
#import <Foundation/Foundation.h>
#include <unistd.h>

@interface T : NSObject @end @implementation T - (void)dealloc { puts("t gone"); [super dealloc]; } - (void)got:(NSNotification *)n { printf("%s\n", [[n name] UTF8String]); printf("%d %d\n", [[n userInfo] count] > 0, (int)[[[n userInfo] objectForKey:NSFileHandleNotificationDataItem] length]); } @end
int main(void) { NSAutoreleasePool *p = [NSAutoreleasePool new]; T *t = [T new]; NSPipe *a = [[NSPipe alloc] init]; NSFileHandle *r = [a fileHandleForReading]; [[NSNotificationCenter defaultCenter] addObserver:t selector:@selector(got:) name:nil object:r]; [r readToEndOfFileInBackgroundAndNotify]; [[a fileHandleForWriting] writeData:[NSData dataWithBytes:"12345" length:5]]; [[a fileHandleForWriting] writeData:[NSData dataWithBytes:"678" length:3]]; [[a fileHandleForWriting] closeFile]; [[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.3]]; [[NSNotificationCenter defaultCenter] removeObserver:t]; [a release]; [t release]; 
 a = [NSPipe new]; r = [[a fileHandleForReading] retain]; NSFileHandle *w = [[a fileHandleForWriting] retain]; [a release]; [w writeData:[NSData dataWithBytes:"abc" length:3]]; [w release]; printf("%d\n", (int)[[r readDataToEndOfFile] length]); [r release];
 int fd[2]; pipe(fd); printf("%d\n", (int)lseek(fd[0], 0, SEEK_CUR)); NSFileHandle *x = [[NSFileHandle alloc] initWithFileDescriptor:fd[0]]; write(fd[1], "zz", 2); [x release]; char b[4]; printf("%d\n", (int)read(fd[0], b, 4)); close(fd[0]); close(fd[1]); [p release]; return 0; }
