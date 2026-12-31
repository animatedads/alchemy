#import <Foundation/Foundation.h>
static void show(NSArray*a){ for(id x in a) printf("<%s>",[x UTF8String]); puts(""); }
int main(){ @autoreleasepool{ NSString*s=@"naïve café €5 😀 Strase";
 printf("%lu %s|%s|%s\n",(unsigned long)s.length,[s substringFromIndex:6].UTF8String,[s substringToIndex:3].UTF8String,[s substringWithRange:NSMakeRange(14,2)].UTF8String);
 show([s componentsSeparatedByString:@"é"]); show([s componentsSeparatedByCharactersInSet:[[NSCharacterSet letterCharacterSet] invertedSet]]);
 printf("%s\n%s\n",[s uppercaseString].UTF8String,[@"ÉCOLE ÑANDÚ ΑΒΓ ДОМ" lowercaseString].UTF8String); printf("%s\n",[@"élan vital über" capitalizedString].UTF8String);
 NSRange r=[s rangeOfString:@"É" options:NSCaseInsensitiveSearch]; printf("%lu %lu\n",(unsigned long)r.location,(unsigned long)r.length);
 NSMutableString*m=[s mutableCopy]; [m replaceOccurrencesOfString:@"é" withString:@"È" options:0 range:NSMakeRange(0,m.length)]; [m insertString:@"→" atIndex:5]; [m deleteCharactersInRange:NSMakeRange(0,2)]; [m replaceCharactersInRange:NSMakeRange(0,1) withString:@"ü"]; puts(m.UTF8String);
 printf("%s|\n",[@"  é x  " stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]].UTF8String); printf("%s\n",[@"éé" stringByPaddingToLength:5 withString:@"ø-" startingAtIndex:0].UTF8String);
 unichar c[3]={0xe9,'x',0x20ac}; printf("%s\n",[NSString stringWithCharacters:c length:3].UTF8String); unichar b[4]; [s getCharacters:b range:NSMakeRange(1,4)]; printf("%x %x %x\n",b[0],b[1],b[2]);
 NSScanner*q=[NSScanner scannerWithString:@"gröse=12 é"]; NSString*k; int n; [q scanUpToString:@"=" intoString:&k]; [q scanString:@"=" intoString:NULL]; [q scanInt:&n]; [q scanString:@"é" intoString:&k]; printf("%s %d %d\n",k.UTF8String,n,q.isAtEnd);
 NSRegularExpression*x=[NSRegularExpression regularExpressionWithPattern:@"(.)é" options:0 error:NULL]; puts([x stringByReplacingMatchesInString:s options:0 range:NSMakeRange(0,s.length) withTemplate:@"[$1]"].UTF8String);
 printf("%d %d %ld\n",[[NSCharacterSet letterCharacterSet] characterIsMember:0xe9],[[NSCharacterSet characterSetWithCharactersInString:@"é€"] characterIsMember:0x20ac],(long)[@"É" caseInsensitiveCompare:@"é"]);
 NSMutableArray*w=[NSMutableArray array]; [s enumerateSubstringsInRange:NSMakeRange(0,s.length) options:NSStringEnumerationByWords usingBlock:^(NSString*z,NSRange a,NSRange e,BOOL*st){ [w addObject:[NSString stringWithFormat:@"%@%lu",[z uppercaseString],(unsigned long)a.location]]; }]; show(w);
 @try{ [s substringToIndex:99]; }@catch(NSException*e){ puts("range"); } NSString*lit=@"après"; printf("%s %lu %s\n",lit.UTF8String,(unsigned long)lit.length,[NSString stringWithFormat:@"%C%@%5.2f",0xfc,@"ñ",1.5].UTF8String); } return 0; }
