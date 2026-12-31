#import <Foundation/Foundation.h>
int main(int argc, const char *argv[]) { @autoreleasepool {
NSUUID *u=[NSUUID UUID]; printf("%lu\n",(unsigned long)u.UUIDString.length); printf("%d\n",arc4random_uniform(1)); srand(1); int r=rand(); printf("%d\n",r>=0);
} return 0; }
