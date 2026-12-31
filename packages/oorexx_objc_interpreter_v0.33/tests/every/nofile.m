#import <Foundation/Foundation.h>
int main(int argc, const char *argv[]) { @autoreleasepool {
NSError *e=nil; NSString *r=[NSString stringWithContentsOfFile:@"/tmp/none/x" encoding:NSUTF8StringEncoding error:&e]; printf("%d %d\n",r==nil,1);
} return 0; }
