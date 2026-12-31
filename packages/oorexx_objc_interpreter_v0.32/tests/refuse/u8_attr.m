// expect NSRangeException 4
#import <Foundation/Foundation.h>
int main(){ @autoreleasepool{ NSMutableAttributedString*s=[[NSMutableAttributedString alloc] initWithString:@"abc"];
[s addAttribute:@"k" value:@1 range:NSMakeRange(2,5)]; } return 0; }
