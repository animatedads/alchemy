#import <Foundation/Foundation.h>
#include <float.h>
#include <math.h>
#import <assert.h>
@interface Ac:NSObject -(void)set:(int)x; @end @implementation Ac -(void)set:(int)x{ NSParameterAssert(x>0); NSAssert(x<10,@"too big: %d",x); printf("ok %d\n",x); } @end
int main(){ @autoreleasepool{ Ac*a=[Ac new]; [a set:3]; for(int i=0;i<2;i++) @try{ [a set:i*20]; }@catch(NSException*e){ printf("%s|%s\n",e.name.UTF8String,e.reason.UTF8String); } assert(1+1==2); NSArray*x=@[@1]; @try{ (void)x[3]; }@catch(NSException*e){ puts(e.name.UTF8String); } @try{ NSMutableDictionary*d=[NSMutableDictionary new]; [d setObject:nil forKey:@"k"]; }@catch(NSException*e){ puts(e.name.UTF8String); } } return 0; }
