// expect DEADLOCK 4
#import <Foundation/Foundation.h>
int main(void) { NSPipe *p = [NSPipe pipe]; NSMutableData *d = [NSMutableData dataWithLength:70000];
 [p.fileHandleForWriting writeData:d]; return 0; }
