#import <Foundation/Foundation.h>
@interface P:NSObject @property(copy) NSString*n; @property int age; @property(strong) P*friend; @end
@implementation P @end
int main(){ @autoreleasepool{ NSMutableArray*a=[NSMutableArray array]; const char*ns[]={"Bo","Al","Cy"}; for(int i=0;i<3;i++){ P*p=[P new]; p.n=@(ns[i]); p.age=30-5*i; p.friend=a.lastObject; [a addObject:p]; }
printf("%s %d %d\n",[[[a valueForKey:@"n"] componentsJoinedByString:@","] UTF8String],[[a valueForKeyPath:@"@sum.age"] intValue],[[a valueForKeyPath:@"@max.age"] intValue]); printf("%.1f\n",[[a valueForKeyPath:@"@avg.age"] doubleValue]);
P*l=a.lastObject; printf("%s\n",[[l valueForKeyPath:@"friend.friend.n"] UTF8String]); [l setValue:@99 forKeyPath:@"friend.age"]; printf("%d\n",[a[1] age]); [l setValue:@"7" forKey:@"age"]; printf("%d\n",l.age); } return 0; }
