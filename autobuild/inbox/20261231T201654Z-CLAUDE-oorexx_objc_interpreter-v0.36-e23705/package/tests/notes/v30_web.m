// expect WEB 4
#import <Foundation/Foundation.h>
int main(void) { @autoreleasepool { NSData *d;
d = [NSURLConnection sendSynchronousRequest:[NSURLRequest requestWithURL:[NSURL URLWithString:@"http://a.example/"]] returningResponse:NULL error:NULL]; printf("%d\n", d == nil); } return 0; }
