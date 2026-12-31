struct R{ int i; R(int k):i(k){} ~R(){ std::cout<<"~"<<i; } };
int main(){
 auto p=std::make_shared<R>(3);
 p=std::make_shared<R>(89);
 std::cout<<"end";
 return 0;
}
