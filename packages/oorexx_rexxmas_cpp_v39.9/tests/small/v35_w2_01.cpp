 struct M{ bool operator()(int a,int b) const { return a%10<b%10; } };
int main(){ std::set<int,M> s{1,11,2}; std::cout<<s.size()<<s.count(21); std::map<int,int,M> m; m[1]=5; m[11]=6; std::cout<<m.size()<<m.begin()->first<<m[21]; m.insert({31,9}); std::cout<<m.size()<<m.contains(2); return 0; }
