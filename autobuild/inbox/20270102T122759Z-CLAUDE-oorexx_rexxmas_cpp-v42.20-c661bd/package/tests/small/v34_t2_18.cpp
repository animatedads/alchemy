 struct S{int a,b;};
int main(){ S s[2]={{1,2},{3,4}},t[2]; memcpy(t,s,sizeof s); std::cout<<t[1].b; memset(t,0,sizeof t); std::cout<<t[1].b; return 0; }
