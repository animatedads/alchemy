#include <iostream>
#include <string>
#include <vector>
#include <map>
int main() {
unsigned long a=1000; short b=-1; char c=-1; unsigned char d=(c-a)*(b%(a|1)); std::cout << (int)d;
return 0; }
