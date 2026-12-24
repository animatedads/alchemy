// expect LEAK 3
#import <Foundation/Foundation.h>
int main() { NSMutableArray *a = [[NSMutableArray alloc] init]; NSMutableArray *b = [[NSMutableArray alloc] init]; [b release]; return (int)[a count]; }
