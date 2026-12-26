 template<class A,class B> struct P{ A a; B b; P(A x,B y):a(x),b(y){} }; template<class First,class Second> P(First,Second)->P<First,Second>;
int main(){ P p(1,'c'); std::cout<<p.a<<p.b; P q{2.5,3}; std::cout<<q.a; return 0; }
