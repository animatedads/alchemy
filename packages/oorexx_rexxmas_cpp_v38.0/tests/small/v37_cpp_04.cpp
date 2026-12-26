 #define V 1
#undef V
#define V 2
#define W (V+V)
#pragma once
#line 100
int main(){ std::cout<<V<<W; return 0; }
