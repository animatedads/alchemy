struct T{ int a[3]; std::string s; int n; };
int main(){
 T x{{7,1,6},"ab",6}; T y=x;
 { T& r=x; r.n=94; }
 std::cout<<x.a[0]<<x.a[1]<<x.a[2]<<x.s<<x.n<<"/"<<y.a[0]<<y.a[1]<<y.a[2]<<y.s<<y.n;
 return 0;
}
