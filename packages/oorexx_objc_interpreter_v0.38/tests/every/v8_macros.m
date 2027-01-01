#import <Foundation/Foundation.h>
#include <float.h>
#include <math.h>
#define STR(x) #x
#define XSTR(x) STR(x)
#define CAT(a,b) a##b
#define LOG(fmt,...) printf("[%s] " fmt "\n",__func__,##__VA_ARGS__)
#define SQ(x) ({ __typeof__(x) _v=(x); _v*_v; })
#define VER 12
#define weakify(v) __weak __typeof__(v) CAT(v,_weak)=v
@interface Q:NSObject @property(copy) void(^f)(void); @end @implementation Q -(void)go{ LOG("go %d",3); } @end
int CAT(ma,in)(){ @autoreleasepool{ printf("%s %s %s\n",STR(a + b),XSTR(VER),STR(VER)); LOG("plain"); int i=3; printf("%d %d\n",SQ(i++),i); Q*q=[Q new]; weakify(q); q.f=^{ printf("%d\n",q_weak!=nil); }; q.f(); [q go]; } return 0; }
