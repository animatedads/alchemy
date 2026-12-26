 struct A{int n;};
int main(){ std::vector<A> a{A{3}}; std::variant<int,std::vector<A>> q=a; std::cout<<q.index(); return 0; }
