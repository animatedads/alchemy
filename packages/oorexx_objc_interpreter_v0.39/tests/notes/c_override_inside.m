// expect OVERRIDE_INSIDE 3
#import <Foundation/Foundation.h>
@interface C : NSCache @end
@implementation C - (id)objectForKey:(id)k { return nil; } @end
int main(void) { return [C new] == nil; }
