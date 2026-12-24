#import <Foundation/Foundation.h>
int main(int argc, const char *argv[]) { @autoreleasepool {
int c,n=0; while ((c=getchar())!=EOF) { if (c==10) n++; } printf("%d\n",n);
} return 0; }
