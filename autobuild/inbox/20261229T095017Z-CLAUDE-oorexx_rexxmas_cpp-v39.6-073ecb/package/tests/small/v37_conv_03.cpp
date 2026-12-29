 
int main(){ double d = 3.99; int i = d; int j = -3.99; float f = 0.1; double e = f; bool b = 0.5; bool b2 = &i; int k = true + true; char ch = 321; unsigned char uc = -1; std::cout<<i<<j<<(e == 0.1)<<b<<b2<<k<<int(ch)<<int(uc)<<(int)3.7e0<<(unsigned)3.9<<int('\xff')<<(1/2)<<(1/2.0)<<(7/-2)<<(-7%3); return 0; }
