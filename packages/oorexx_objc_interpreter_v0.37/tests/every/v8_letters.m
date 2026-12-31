#import <Foundation/Foundation.h>
int main(){ @autoreleasepool{ for(NSString*s in @[@"աբգ",@"Ӂж",@"ωά",@"ñǆ",@"ẏ",@"हिन्दी१२"]) printf("%s %s %lu %d\n",s.uppercaseString.UTF8String,s.lowercaseString.UTF8String,(unsigned long)[s rangeOfCharacterFromSet:[NSCharacterSet letterCharacterSet].invertedSet].location==NSNotFound?0ul:1ul,[@"аб" caseInsensitiveCompare:@"АБ"]==NSOrderedSame); } return 0; }
