int main(){ std::function<long long(int)> f=[&](int n)->long long { return n; }; std::map<int,long long> m; m[1]=2; std::cout<<f(3)<<m[1]; return 0; }
