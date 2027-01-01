#import <Foundation/Foundation.h>
int main(int argc, const char *argv[]) { @autoreleasepool {
int r=0; @try { NSArray *a=@[]; (void)a[2]; } @catch(NSException *e) { r=1; printf("%s\n",[e.name UTF8String]); } @finally { r+=10; } printf("%d\n",r);
} return 0; }
