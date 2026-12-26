struct E:std::runtime_error{ int c; E(int k):std::runtime_error("E"),c(k){} };
struct G{ int i; G(int k):i(k){} ~G(){ std::cout<<"~"<<i; } };
int t(int k){ G g(k); if(k%3==0) throw E(k); if(k%3==1) throw std::string("s"); return k; }
int main(){
 try{ throw std::out_of_range("o"); }catch(std::logic_error& e){ std::cout<<"L"<<e.what()<<" "; }catch(std::exception& e){ std::cout<<"X"; }
 std::cout<<"end";
 return 0;
}
