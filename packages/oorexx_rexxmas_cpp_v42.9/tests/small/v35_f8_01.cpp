 void f(std::true_type){std::cout<<"T";} void f(std::false_type){std::cout<<"F";}
int main(){ f(std::true_type{}); f(std::false_type()); return 0; }
