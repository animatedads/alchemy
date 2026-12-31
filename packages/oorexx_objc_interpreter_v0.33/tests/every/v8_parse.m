#import <Foundation/Foundation.h>
#import <objc/runtime.h>
#include <ctype.h>
#include <math.h>
@interface Lx:NSObject{ const char*p; } -(double)calc:(NSString*)s; @end
@implementation Lx -(void)ws{ while(isspace((unsigned char)*p)) p++; }
-(double)atom{ [self ws]; if(*p=='('){ p++; double v=[self sum]; [self ws]; if(*p!=')') [NSException raise:@"Syntax" format:@"expected ) at '%c'",*p?*p:'$']; p++; return v; } if(*p=='-'){ p++; return -[self atom]; } char*e; double v=strtod(p,&e); if(e==p) [NSException raise:@"Syntax" format:@"number expected"]; p=e; return v; }
-(double)prod{ double v=[self atom]; for(;;){ [self ws]; if(*p=='*'){ p++; v*=[self atom]; } else if(*p=='/'){ p++; v/=[self atom]; } else return v; } }
-(double)sum{ double v=[self prod]; for(;;){ [self ws]; if(*p=='+'){ p++; v+=[self prod]; } else if(*p=='-'){ p++; v-=[self prod]; } else return v; } }
-(double)calc:(NSString*)s{ p=s.UTF8String; double v=[self sum]; if(*p) [NSException raise:@"Syntax" format:@"left over: %s",p]; return v; } @end
int main(){ @autoreleasepool{ Lx*l=[Lx new]; for(NSString*s in @[@"1+2*3",@"(1+2)*3 - -4",@"1/0",@"-1/0",@"2*(3",@"7 7",@"1e3/8",@""]){ @try{ printf("%s = %g\n",s.UTF8String,[l calc:s]); }@catch(NSException*e){ printf("%s: %s\n",s.UTF8String,e.reason.UTF8String); } } } return 0; }
