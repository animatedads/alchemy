 int x; int* p = &x; int* q = nullptr; int n = -5; int k = 2; struct S{ explicit operator bool() const { return true; } } s;
int main(){ if(p) std::cout<<1; if(!q) std::cout<<2; if(n) std::cout<<3; while(k--) std::cout<<k; std::cout<<(p && !q)<<(q ? 1 : 0)<<!!n<<(bool)0.0<<(nullptr == q)<<(0 == q)<<static_cast<bool>(s); return 0; }
