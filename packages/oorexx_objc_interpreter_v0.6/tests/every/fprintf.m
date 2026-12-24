#import <Foundation/Foundation.h>
int main(int argc, const char *argv[]) { @autoreleasepool {
fprintf(stderr,"err\n"); fprintf(stdout,"out %d\n",3); fputs("puts\n",stdout); fputc(65,stdout); putchar(10); NSString *s=[NSString stringWithCString:"abc" encoding:NSUTF8StringEncoding]; printf("%s %d\n",[s cStringUsingEncoding:NSUTF8StringEncoding],isdigit('5')!=0);
} return 0; }
