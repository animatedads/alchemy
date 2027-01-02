 template<class It> struct C{ struct In{ It a_; int a; }; It b,e; C(It x,It y):b(x),e(y){} In n() const { return {b,int(e-b)}; } };
int main(){ std::vector<int> v{1,2,3}; std::cout<<C<std::vector<int>::const_iterator>(v.begin(),v.end()).n().a; return 0; }
