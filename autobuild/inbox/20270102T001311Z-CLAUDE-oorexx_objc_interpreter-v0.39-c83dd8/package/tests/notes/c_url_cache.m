// expect URL_CACHE 3
#import <Foundation/Foundation.h>
int main(void) { @autoreleasepool { NSURL *u = [NSURL URLWithString: @"http://a.b"]; [[NSURLCache sharedURLCache] storeCachedResponse: [[NSCachedURLResponse alloc] initWithResponse: [[NSURLResponse alloc] initWithURL: u MIMEType: nil expectedContentLength: 0 textEncodingName: nil] data: [NSData data]] forRequest: [NSURLRequest requestWithURL: u]]; } return 0; }
