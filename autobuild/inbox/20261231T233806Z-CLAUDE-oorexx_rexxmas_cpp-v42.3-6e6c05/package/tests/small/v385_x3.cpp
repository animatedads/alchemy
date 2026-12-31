#include <bits/stdc++.h>
int main(){ std::vector<int> v{1, 2, 3, 4}; auto odd = [](int x){ return x % 2 == 1; }; std::cout<<std::count_if(v.begin(), v.end(), std::not_fn(odd)); auto nf = std::not_fn(odd); std::cout<<nf(3)<<nf(4); v.erase(std::remove_if(v.begin(), v.end(), std::not_fn(odd)), v.end()); std::cout<<v.size(); }
