#import <Foundation/Foundation.h>
#import <dispatch/dispatch.h>
#import <objc/runtime.h>
#include <string.h>
#include <math.h>
@interface Matrix:NSObject{ double*d; } @property(readonly) NSUInteger rows,cols; -(instancetype)initWithRows:(NSUInteger)r cols:(NSUInteger)c; -(double)at:(NSUInteger)i :(NSUInteger)j; -(void)set:(double)v at:(NSUInteger)i :(NSUInteger)j; -(Matrix*)times:(Matrix*)o; @end
@implementation Matrix -(instancetype)initWithRows:(NSUInteger)r cols:(NSUInteger)c{ if(self=[super init]){ _rows=r; _cols=c; d=calloc(r*c,sizeof(double)); } return self; } -(void)dealloc{ free(d); puts("freed"); } -(double)at:(NSUInteger)i :(NSUInteger)j{ return d[i*_cols+j]; } -(void)set:(double)v at:(NSUInteger)i :(NSUInteger)j{ d[i*_cols+j]=v; } -(Matrix*)times:(Matrix*)o{ Matrix*m=[[Matrix alloc] initWithRows:_rows cols:o.cols]; for(NSUInteger i=0;i<_rows;i++) for(NSUInteger j=0;j<o.cols;j++){ double s=0; for(NSUInteger k=0;k<_cols;k++) s+=[self at:i :k]*[o at:k :j]; [m set:s at:i :j]; } return m; } @end
int main(){ @autoreleasepool{ Matrix*a=[[Matrix alloc] initWithRows:2 cols:2]; [a set:1 at:0 :0]; [a set:2 at:0 :1]; [a set:3 at:1 :0]; [a set:4 at:1 :1]; Matrix*b=[a times:a]; printf("%g %g %g %g\n",[b at:0 :0],[b at:0 :1],[b at:1 :0],[b at:1 :1]); } return 0; }
