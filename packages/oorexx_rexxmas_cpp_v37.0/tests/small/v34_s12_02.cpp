struct S{ int a[3]; char t[4]; int g[2][2]; double z=1.5; };
int main(){ S s{{1,2},"ab",{{1,2},{3}}}; std::cout<<s.a[1]<<s.a[2]<<s.t<<s.g[1][0]<<s.g[1][1]<<s.z; S u{.t="q",.z=2.5}; std::cout<<u.a[0]<<u.t<<u.z; std::vector<S> v{{{1},"x",{},1},{{2,3},"y"}}; std::cout<<v[1].a[1]<<v[0].t<<v[1].z; return 0; }
