 struct S{ int k=0; template<class... A> S(A&&... x){ k=(x+...); } };
int main(){ S a(1,2,3); std::cout<<a.k; return 0; }
