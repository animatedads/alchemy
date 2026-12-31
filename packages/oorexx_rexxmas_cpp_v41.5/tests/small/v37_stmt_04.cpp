 struct S{ ~S(){ std::cout<<'~'; } };
int main(){ int i = 0; again: if(++i < 3) goto again; std::cout<<i; for(int a = 0; a < 3; ++a) for(int b = 0; b < 3; ++b) if(a * b == 2) goto done; done: std::cout<<"d"; { goto skip; std::cout<<"never"; skip: ; } int k = 0; loop: { S s; if(++k < 2) goto loop; } std::cout<<k; return 0; }
