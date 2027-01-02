// expect NULL_POINTER 4
#import <Foundation/Foundation.h>
int main() { char b[9]; FILE *f = fopen("/no/such", "r");
fgets(b, 9, f); return 0; }
