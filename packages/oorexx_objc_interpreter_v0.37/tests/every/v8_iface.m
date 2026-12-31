#import <Foundation/Foundation.h>
#include <float.h>
#include <math.h>
@protocol DS<NSObject> -(NSInteger)rows; -(NSString*)row:(NSInteger)i; @optional -(void)did:(NSInteger)i; @end
@interface Tbl:NSObject @property(nonatomic,weak) id<DS> src; -(void)render; -(void)tap:(NSInteger)i; @end
@implementation Tbl -(void)render{ for(NSInteger i=0;i<[_src rows];i++) printf("%ld. %s\n",(long)i+1,[[_src row:i] UTF8String]); } -(void)tap:(NSInteger)i{ if([_src respondsToSelector:@selector(did:)]) [_src did:i]; else puts("(no)"); } @end
@interface Ctl:NSObject<DS>{ NSArray*d; Tbl*t; } -(void)show; @end @implementation Ctl -(void)show{ d=@[@"x",@"y"]; t=[Tbl new]; t.src=self; [t render]; [t tap:1]; } -(NSInteger)rows{ return d.count; } -(NSString*)row:(NSInteger)i{ return d[i]; } -(void)did:(NSInteger)i{ printf("tap %s\n",[d[i] UTF8String]); } @end
int main(){ @autoreleasepool{ [[Ctl new] show]; Tbl*q=[Tbl new]; [q render]; [q tap:0]; } return 0; }
