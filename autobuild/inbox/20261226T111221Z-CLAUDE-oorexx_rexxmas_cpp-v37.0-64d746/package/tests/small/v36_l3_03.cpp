 struct A{ int k; A(int x):k(x){} ~A(){ std::cout<<'~'; } }; struct T{ A& r; A own; T(A& x):r(x),own(5){ throw 1; } };
int main(){ A a(1); try{ T t(a); } catch(int){ std::cout<<'!'; } std::cout<<a.k; return 0; }
