// expect NULL_POINTER 3
#import <Foundation/Foundation.h>
int main() { int (*c)(const char *, const char *) = strcmp; return c("a", NULL); }
