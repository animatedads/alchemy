 template<class It> struct C{ It b,e; C(It x,It y):b(x),e(y){} int n() const { return e-b; } };
int main(){ std::vector<int> v{1,2,3}; std::cout<<C<std::vector<int>::const_iterator>(v.begin(),v.end()).n(); return 0; }
