 struct P { int n; int val() const { return n; } };
int main(){ std::forward_list<P> f{{5}}; std::cout << f.begin()->val() << '\n'; return 0; }
