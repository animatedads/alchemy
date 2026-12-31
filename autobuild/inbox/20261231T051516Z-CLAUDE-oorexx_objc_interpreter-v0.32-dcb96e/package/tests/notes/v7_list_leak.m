// expect MEMORY_LEAK 5
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
@interface T:NSObject -(NSString*)mk; -(int)two:(int)x; @end @implementation T -(NSString*)mk{ return [NSString stringWithFormat:@"%d",4]; } -(int)two:(int)x{ return 2*x; } @end
int main(){ unsigned n; Method*m=class_copyMethodList([T class],&n); printf("%u\n",n); return 0; }
