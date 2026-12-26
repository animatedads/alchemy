struct R{ int i; R(int k):i(k){} ~R(){ std::cout<<"~"<<i; } };
std::unique_ptr<R> mk(int k){ return std::make_unique<R>(k); }
int main(){
 auto a=mk(8); std::unique_ptr<R> b;
 { b=std::move(a); std::cout<<(a==nullptr)<<(b?b->i:0)<<" "; }
 std::cout<<(a?1:0)<<(b?1:0);
 return 0;
}
