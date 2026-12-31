#import <Foundation/Foundation.h>
#import <dispatch/dispatch.h>
@interface Ps:NSObject{ const char*p; } +(double)eval:(NSString*)s; @end @interface Ps() -(double)sum; @end
@implementation Ps -(void)ws{ while(*p==' ')p++; } -(double)atom{ [self ws]; if(*p=='('){ p++; double v=[self sum]; [self ws]; if(*p!=')') @throw [NSException exceptionWithName:@"Syntax" reason:@"missing )" userInfo:nil]; p++; return v; } if(*p=='-'){ p++; return -[self atom]; } char*e; double v=strtod(p,&e); if(e==p) [NSException raise:@"Syntax" format:@"unexpected '%c'",*p?*p:'$']; p=e; return v; }
-(double)prod{ double v=[self atom]; for(;;){ [self ws]; if(*p=='*'){ p++; v*=[self atom]; } else if(*p=='/'){ p++; v/=[self atom]; } else return v; } } -(double)sum{ double v=[self prod]; for(;;){ [self ws]; if(*p=='+'){ p++; v+=[self prod]; } else if(*p=='-'){ p++; v-=[self prod]; } else return v; } }
+(double)eval:(NSString*)s{ Ps*x=[self new]; x->p=s.UTF8String; double v=[x sum]; if(*x->p) [NSException raise:@"Syntax" format:@"left: %s",x->p]; return v; } @end
int main(){ @autoreleasepool{ for(NSString*s in @[@"1+2*3",@"(1+2)*-3",@"8/4/2",@"2*(3",@"1 2",@"*"]) @try{ printf("%g\n",[Ps eval:s]); }@catch(NSException*e){ printf("%s: %s\n",e.name.UTF8String,e.reason.UTF8String); } } return 0; }
