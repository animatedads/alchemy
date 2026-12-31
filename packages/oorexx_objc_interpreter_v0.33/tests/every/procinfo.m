#import <Foundation/Foundation.h>
int main(int argc, const char *argv[]) { @autoreleasepool {
NSProcessInfo *i=[NSProcessInfo processInfo]; printf("%lu\n",(unsigned long)i.arguments.count); printf("%d\n",argc);
} return 0; }
