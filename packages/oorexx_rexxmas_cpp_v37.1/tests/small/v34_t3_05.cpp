 enum class K:char{X='x',Y='y'};
int main(){ std::map<K,int> m; m[K::X]=2; K k=K::X; std::cout<<m[k]<<m[static_cast<K>('x')]<<m.count(K::Y); return 0; }
