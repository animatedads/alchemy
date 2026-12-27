int x=8;
namespace N{ int x=6; int f(){ return x; } namespace M{ int g(){ return x*2; } } }
int outer(){ return x; }
int main(){
 std::cout<<x<<N::x<<N::f()<<N::M::g()<<" ";
 return 0;
}
