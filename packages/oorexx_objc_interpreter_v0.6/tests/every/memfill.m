#import <Foundation/Foundation.h>
int main() { int d[3][2]; memset(d, -1, sizeof d); unsigned char b[4]; memset(b, 255, 3); b[3] = 1; long z[2]; memset(z, 0, sizeof z); printf("%d %d %d %d %ld\n", d[0][0], d[2][1], b[2], b[3], z[1]); char s[5]; while (fgets(s, sizeof s, stdin)) printf("[%s]", s); printf("%d\n", feof(stdin) != 0); return 0; }
