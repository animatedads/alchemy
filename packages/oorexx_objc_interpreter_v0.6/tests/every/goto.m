#import <Foundation/Foundation.h>
int main(int argc, const char *argv[]) { @autoreleasepool {
int i=0; again: i++; if (i<3) goto again; printf("%d\n",i);
} return 0; }
