// expect NOTHING 0
#import <Foundation/Foundation.h>
@interface V:NSObject @property(copy) void(^cb)(void); @end @implementation V -(void)go{ __weak typeof(self) w=self; self.cb=^{ __strong typeof(self) s=w; puts(s?"y":"n"); }; } @end
int main(){ @autoreleasepool{ V*v=[V new]; [v go]; v.cb(); } return 0; }
