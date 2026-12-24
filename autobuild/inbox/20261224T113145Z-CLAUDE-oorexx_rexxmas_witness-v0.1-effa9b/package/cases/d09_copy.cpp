#include <iostream>
#include <vector>
int main(){std::vector<int> a{1,2};auto b=a;b[0]=9;std::string s="ab";auto t=s;t+="c";std::cout<<a[0]<<b[0]<<s<<t;return 0;}
