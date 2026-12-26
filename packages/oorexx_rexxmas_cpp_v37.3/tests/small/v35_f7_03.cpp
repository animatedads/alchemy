 struct A:std::true_type{}; struct B:std::false_type{}; struct C:std::integral_constant<int,7>{};
int main(){ std::cout<<A::value<<B::value<<std::true_type::value<<C::value; if(A()) std::cout<<"t"; return 0; }
