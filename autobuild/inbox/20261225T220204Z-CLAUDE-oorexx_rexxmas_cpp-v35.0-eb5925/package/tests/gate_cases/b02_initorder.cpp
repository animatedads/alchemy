struct M{ int a; int b; int c=9; M(int x):a(x),b(a*2){ c+=b; } M():M(8){ c++; } };
struct K{ M m; int t[3]; K():m(8),t{6,3,5}{ } };
int main(){
 M m(4); M d; K k;
 std::cout<<m.a<<" "<<m.b<<" "<<m.c<<" "<<d.a<<" "<<d.c<<" "<<k.m.b<<" "<<k.t[0]+k.t[1]*k.t[2];
 return 0;
}
