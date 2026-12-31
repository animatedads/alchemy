// expect NO_FILE 5
#import <Foundation/Foundation.h>
int main(void) { @autoreleasepool { NSURLSession *s = [NSURLSession sharedSession]; NSMutableURLRequest *m = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:@"http://a.example/"]]; m.HTTPMethod = @"PUT";
  NSURL *u = [NSURL fileURLWithPath:@"/tmp/none"];
  NSURLSessionUploadTask *t = [s uploadTaskWithRequest:m fromFile:u];
  printf("%d\n", (int)t.state); } return 0; }
