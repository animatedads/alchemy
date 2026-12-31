#import <Foundation/Foundation.h>
typedef NS_OPTIONS(NSUInteger,Perm){ R=1<<0, W=1<<1, X=1<<2, All=R|W|X };
typedef NS_ENUM(NSInteger,Day){ Mon=1, Tue, Sun=7 };
static NSString* show(Perm p){ NSMutableString*s=[NSMutableString string]; [s appendString:p&R?@"r":@"-"]; [s appendString:p&W?@"w":@"-"]; [s appendString:p&X?@"x":@"-"]; return s; }
int main(){ @autoreleasepool{ Perm p=R|X; printf("%s ",[show(p) UTF8String]); p^=All; printf("%s ",[show(p) UTF8String]); p&=~W; printf("%s\n",[show(p) UTF8String]); for(Day d=Mon;d<=Sun;d++) switch(d){ case Mon: case Sun: printf("%ld ",(long)d); break; case Tue: printf("T "); default: break; } puts(""); } return 0; }
