 struct M{ M(int k){ std::cout<<'M'<<k; } ~M(){ std::cout<<"~M"; } }; struct B{ B(){ std::cout<<'B'; } B(int k){ std::cout<<'B'<<k; } ~B(){ std::cout<<"~B"; } }; struct D: B{ M m1{1}; M m2; D(): m2(2){ std::cout<<'D'; } D(int k): B(k), m2(k), m1(k + 1){ std::cout<<'d'; } ~D(){ std::cout<<"~D"; } };
int main(){ { D d; } std::cout<<'|'; { D d(5); } return 0; }
