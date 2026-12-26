struct M{ int v; bool operator==(int o) const { return v==o; } std::strong_ordering operator<=>(int o) const { return v<=>o; } std::strong_ordering operator<=>(const M& o) const { return v<=>o.v; } };
int main(){ M a{5}; std::cout<<(a<M{6})<<(a==5)<<(5==a)<<(a!=4)<<(7>a); return 0; }
