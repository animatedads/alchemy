#include <string.h>
int main() { char a[4]="abc"; char b[4]; memcpy(b,a,4); return b[1]; }
