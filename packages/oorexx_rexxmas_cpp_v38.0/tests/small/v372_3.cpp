#include <bits/stdc++.h>
void f(char){std::cout<<"c";} void f(signed char){std::cout<<"s";} void f(unsigned char){std::cout<<"u";}
struct P { signed char a; const signed char b = 3; };
int main(){ signed char a = 65; const signed char b = -1; signed char arr[3] = {1,2,3}; f(a); f('x'); f((unsigned char)1); std::cout<<a<<int(b)<<int(arr[2])<<sizeof(a)<<std::is_same_v<signed char, char><<std::is_same_v<signed char, std::int8_t>;
 signed char* p = arr; p[1] = 100; arr[1] += 100; std::cout<<int(arr[1]); P q; q.a = 'z'; std::cout<<q.a<<int(q.b); std::vector<signed char> v{1,2}; std::cout<<int(v[1])<<int(std::numeric_limits<signed char>::min())<<'\n'; printf("%d %c\n", a, a); }
