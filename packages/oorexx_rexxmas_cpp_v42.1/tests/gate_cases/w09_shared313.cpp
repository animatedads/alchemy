struct R{ int i; R(int k):i(k){} ~R(){ std::cout<<"~"<<i; } };
int main(){
 auto p=std::make_shared<R>(3);
 { std::vector<std::shared_ptr<R>> v(2,p); std::cout<<p.use_count()<<" "; }
 std::cout<<"end";
 return 0;
}
