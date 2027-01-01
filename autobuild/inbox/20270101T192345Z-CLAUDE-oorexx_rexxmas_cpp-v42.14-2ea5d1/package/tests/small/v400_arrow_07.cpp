 #include <vector>
int main(){ struct P { int n; int get() const { return n; } }; std::vector<P> v{{1},{2}}; std::vector<P*> q{&v[1]}; auto qi = q.begin(); std::cout << (*qi)->get() << '\n'; return 0; }
