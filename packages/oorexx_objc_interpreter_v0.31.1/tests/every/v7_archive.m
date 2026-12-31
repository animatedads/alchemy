#import <Foundation/Foundation.h>
#import <dispatch/dispatch.h>
@interface Pn:NSObject<NSCoding> @property(copy) NSString*n; @property int a; @end @implementation Pn -(void)encodeWithCoder:(NSCoder*)c{ [c encodeObject:_n forKey:@"n"]; [c encodeInt:_a forKey:@"a"]; } -(id)initWithCoder:(NSCoder*)c{ if((self=[super init])){ _n=[c decodeObjectForKey:@"n"]; _a=[c decodeIntForKey:@"a"]; } return self; } @end
int main(){ @autoreleasepool{ Pn*p=[Pn new]; p.n=@"Zoe"; p.a=31; NSData*d=[NSKeyedArchiver archivedDataWithRootObject:p]; Pn*q=[NSKeyedUnarchiver unarchiveObjectWithData:d]; printf("%s %d %d\n",q.n.UTF8String,q.a,q!=p); } return 0; }
