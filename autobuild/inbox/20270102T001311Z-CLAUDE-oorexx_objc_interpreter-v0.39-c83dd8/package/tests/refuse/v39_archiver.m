// expect UNSUPPORTED 5 arc
#import <Foundation/Foundation.h>
@interface A : NSKeyedArchiver @end
@implementation A
- (void) encodeObject: (id) o forKey: (NSString *) k { [super encodeObject: o forKey: k]; }
@end
int main(void) { return 0; }
