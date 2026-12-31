union U{ unsigned i; unsigned char c[4]; };
struct Bf{ unsigned a:3; unsigned b:5; };
struct Sz{ char c; int i; char d; };
int main(){
 { Bf b; b.a=3&7; b.b=26&31; std::cout<<b.a<<b.b<<sizeof(b)<<" "; }
 return 0;
}
