struct C{ static int n; int id; C():id(++n){} C(const C& o):id(o.id*10){ n++; } ~C(){ n--; } static int count(){ return n; } };
int C::n=0;
int next(){ static int k=5; k+=3; return k; }
int main(){
 C::n=0;
 C a;
 { C* p=new C[3]; std::cout<<C::n<<p[1].id<<" "; delete[] p; }
 std::cout<<C::count()<<a.id;
 return 0;
}
