template<class... T> auto sum(T... t){ return (t+...); } template<class... T> void pr(const T&... t){ ((std::cout<<t<<","),...); }
int main(){ std::cout<<sum(1,2,3)<<" "; pr(1,"b",2.5); return 0; }
