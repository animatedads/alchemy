#import <Foundation/Foundation.h>
@interface Nd:NSObject<NSSecureCoding> @property(copy) NSString*n; @property(strong) NSMutableArray<Nd*>*kids; @property(weak) Nd*up; @property double w; @property BOOL on; @end
@implementation Nd +(BOOL)supportsSecureCoding{ return YES; } -(instancetype)init{ if((self=[super init])) _kids=[NSMutableArray new]; return self; }
-(void)encodeWithCoder:(NSCoder*)c{ [c encodeObject:self.n forKey:@"n"]; [c encodeObject:self.kids forKey:@"k"]; [c encodeObject:self.up forKey:@"u"]; [c encodeDouble:self.w forKey:@"w"]; [c encodeBool:self.on forKey:@"o"]; }
-(instancetype)initWithCoder:(NSCoder*)c{ if((self=[super init])){ _n=[c decodeObjectForKey:@"n"]; _kids=[c decodeObjectForKey:@"k"]; _up=[c decodeObjectForKey:@"u"]; _w=[c decodeDoubleForKey:@"w"]; _on=[c decodeBoolForKey:@"o"]; } return self; }
@end
int main(){ @autoreleasepool{ Nd*r=[Nd new]; r.n=@"r"; r.w=1.25; for(int i=0;i<2;i++){ Nd*k=[Nd new]; k.n=[NSString stringWithFormat:@"k%d",i]; k.up=r; k.on=i; [r.kids addObject:k]; }
 NSData*d=[NSKeyedArchiver archivedDataWithRootObject:r]; r.n=@"changed"; Nd*q=[NSKeyedUnarchiver unarchiveObjectWithData:d]; printf("%s %.2f %lu %s %d %d %d\n",q.n.UTF8String,q.w,(unsigned long)q.kids.count,q.kids[1].n.UTF8String,q.kids[1].on,q.kids[0].up==q,q.kids[0]==r.kids[0]);
 NSDictionary*m=@{@"a":@[@1,@2.5,@YES],@"b":[NSNull null]}; NSDictionary*z=[NSKeyedUnarchiver unarchiveObjectWithData:[NSKeyedArchiver archivedDataWithRootObject:m]]; printf("%d %d\n",[z isEqual:m],z==m); } return 0; }
