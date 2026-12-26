 enum class K:char{X='x'};
int main(){ auto k=static_cast<K>('x'); std::cout<<(char)k<<sizeof(k)<<static_cast<int>(k); std::map<K,int> m; m[k]=2; std::cout<<m[K::X]; return 0; }
