#import <Foundation/Foundation.h>
@interface Pt : NSObject <NSCopying> @property (nonatomic) int x; @end
@implementation Pt
- (id)copyWithZone:(NSZone *)z { Pt *p=[[[self class] allocWithZone:z] init]; p.x=self.x; return p; }
- (BOOL)isEqual:(id)o { if(self==o) return YES; if(![o isKindOfClass:[Pt class]]) return NO; return ((Pt*)o).x==self.x; }
- (NSUInteger)hash { return self.x; }
- (NSString *)description { return [NSString stringWithFormat:@"<Pt %d>",self.x]; }
@end
int main(int argc, const char *argv[]) { @autoreleasepool {
Pt *a=[[Pt alloc] init]; a.x=3; Pt *b=[a copy]; b.x=4; printf("%d %d %d\n",a.x,b.x,[a isEqual:b]); NSMutableSet *s=[NSMutableSet set]; [s addObject:a]; b.x=3; printf("%d\n",[s containsObject:b]); printf("%s\n",[[NSString stringWithFormat:@"%@",a] UTF8String]);
} return 0; }
