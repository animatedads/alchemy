// expect USE_AFTER_FREE 5
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
@interface T:NSObject -(NSString*)mk; -(int)two:(int)x; @end @implementation T -(NSString*)mk{ return [NSString stringWithFormat:@"%d",4]; } -(int)two:(int)x{ return 2*x; } @end
int main(){ unsigned n; Method*m=class_copyMethodList([T class],&n); free(m); puts(sel_getName(method_getName(m[0]))); return 0; }
