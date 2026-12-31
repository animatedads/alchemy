// expect SENTENCES 4
#import <Foundation/Foundation.h>
int main(void) { @autoreleasepool {
  [@"One. Two." enumerateSubstringsInRange:NSMakeRange(0, 9) options:NSStringEnumerationBySentences usingBlock:^(NSString *s, NSRange r, NSRange e, BOOL *stop) { NSLog(@"%@", s); }];
} return 0; }
