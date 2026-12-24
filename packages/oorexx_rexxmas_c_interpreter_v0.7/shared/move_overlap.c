#include <string.h>
int main() { char a[4]="abc"; memmove(a+1,a,3); return a[3]; }
