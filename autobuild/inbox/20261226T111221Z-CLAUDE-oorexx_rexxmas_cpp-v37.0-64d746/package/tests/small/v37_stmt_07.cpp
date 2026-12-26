 struct S{ int k; S(int x):k(x){ std::cout<<'+'<<k; } ~S(){ std::cout<<'-'<<k; } };
int main(){ { S a(1); { S b(2); } S c(3); } std::cout<<'|'; for(int i = 0; i < 2; ++i){ S s(i); if(i == 0) continue; } std::cout<<'|'; try { S t(7); throw 1; } catch(int){ std::cout<<'c'; } S(8); std::cout<<'|'; const S& r = S(9); std::cout<<'e'; return 0; }
