 struct C{}; struct K{int operator()(int x){return x;}}; template<class T> concept Cmp=requires(T a,T b){ {a<b}->std::same_as<bool>; {a==b}->std::convertible_to<bool>; }; auto l=[](int x){return x;}; template<class F> concept Call=requires(F f){ f(1); };
int main(){ std::cout<<Cmp<int><<Cmp<C><<Call<K><<Call<int>; return 0; }
