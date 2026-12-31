#import <Foundation/Foundation.h>
#define SQ(x) ((x)*(x))
#define LIMIT 10
#define NAME "nm"
static NSString *const kKey=@"key";
extern int unusedThing;
int main(int argc, const char *argv[]) { @autoreleasepool {
printf("%d %d\n",SQ(3),LIMIT); printf("%s\n",NAME); NSLog(@"%s:%d",__FUNCTION__,1);
} return 0; }
