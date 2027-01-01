struct O{ int x=8; }; struct S{ std::map<int,int> m; std::vector<int> v; std::set<std::string> t; O o; }; void f(const S& s){ std::cout<<s.v[0]<<s.o.x; }
int main(){ S s{{},{1,2},{"a","b"},{3}}; std::cout<<s.m.size()<<s.v.size()<<s.t.count("a")<<s.o.x; S q{{{1,2}},{},{"z"},{}}; std::cout<<q.m[1]<<q.v.size()<<q.t.size()<<q.o.x; f({{},{5},{},{7}}); return 0; }
