 int i; int& f();
int main(){ std::cout<<std::is_lvalue_reference_v<decltype((i))><<std::is_lvalue_reference_v<decltype(i)><<std::is_rvalue_reference_v<decltype(std::move(i))><<std::is_same_v<decltype(i + 1), int><<std::is_same_v<decltype(f()), int&><<std::is_same_v<decltype(++i), int&><<std::is_same_v<decltype(i++), int>; return 0; }
