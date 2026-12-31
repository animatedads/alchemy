#import <Foundation/Foundation.h>
#include <float.h>
#include <math.h>
@interface St:NSObject{ NSMutableArray<NSNumber*>*x; } -(void)add:(double)v; @property(readonly) double mean,sd,median,lo,hi; @end
@implementation St -(id)init{ if((self=[super init])) x=[NSMutableArray new]; return self; } -(void)add:(double)v{ [x addObject:@(v)]; } -(double)mean{ double s=0; for(NSNumber*n in x) s+=n.doubleValue; return s/x.count; } -(double)sd{ double m=self.mean,s=0; for(NSNumber*n in x) s+=pow(n.doubleValue-m,2); return sqrt(s/(x.count-1)); } -(double)median{ NSArray*a=[x sortedArrayUsingSelector:@selector(compare:)]; NSUInteger n=a.count; return n%2?[a[n/2] doubleValue]:([a[n/2-1] doubleValue]+[a[n/2] doubleValue])/2; } -(double)lo{ double m=INFINITY; for(NSNumber*n in x) m=fmin(m,n.doubleValue); return m; } -(double)hi{ double m=-INFINITY; for(NSNumber*n in x) m=fmax(m,n.doubleValue); return m; } @end
int main(){ @autoreleasepool{ St*s=[St new]; printf("%d %f\n",isnan(s.mean)!=0,s.lo); for(NSNumber*n in @[@3,@1.5,@4,@1,@5.25]) [s add:n.doubleValue]; printf("%.4f %.4f %g %g %g\n",s.mean,s.sd,s.median,s.lo,s.hi); } return 0; }
