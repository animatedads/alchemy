#import <Foundation/Foundation.h>
@interface Mat:NSObject{ double*d; int r,c; } -(id)initR:(int)a c:(int)b; -(double*)at:(int)i :(int)j; -(Mat*)times:(Mat*)o; @end
@implementation Mat -(id)initR:(int)a c:(int)b{ if((self=[super init])){ r=a;c=b;d=calloc(a*b,sizeof(double)); } return self; } -(void)dealloc{ free(d); printf("~%dx%d ",r,c); }
-(double*)at:(int)i :(int)j{ return &d[i*c+j]; } -(Mat*)times:(Mat*)o{ Mat*m=[[Mat alloc] initR:r c:o->c]; for(int i=0;i<r;i++)for(int j=0;j<o->c;j++)for(int k=0;k<c;k++) *[m at:i :j]+=*[self at:i :k]**[o at:k :j]; return m; }
-(NSString*)description{ NSMutableString*s=[NSMutableString string]; for(int i=0;i<r*c;i++)[s appendFormat:@"%g%c",d[i],(i+1)%c?' ':';']; return s; } @end
int main(){ @autoreleasepool{ Mat*a=[[Mat alloc] initR:2 c:3],*b=[[Mat alloc] initR:3 c:2]; for(int i=0;i<6;i++){ *[a at:i/3 :i%3]=i+1; *[b at:i/2 :i%2]=6-i; } printf("%s\n",[[a times:b] description].UTF8String); puts("end"); } puts(""); return 0; }
