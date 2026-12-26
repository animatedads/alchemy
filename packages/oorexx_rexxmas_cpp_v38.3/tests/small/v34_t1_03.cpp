 struct R{unsigned long long s; unsigned n(){ s=s*6364136223846793005ULL+1442695040888963407ULL; auto x=static_cast<unsigned>(((s>>18)^s)>>27); auto r=static_cast<int>(s>>59); return (x>>r)|(x<<((-r)&31));}};
int main(){ R r{42}; std::cout<<r.n(); return 0; }
