int main(){ std::unordered_set<int> a{1,2},b{2,1},c{1,3}; std::cout<<(a==b)<<(a==c)<<(a!=c); std::unordered_map<std::string,int> m{{"a",1},{"b",2}},n{{"b",2},{"a",1}}; std::cout<<(m==n); return 0; }
