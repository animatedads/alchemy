 struct T{ char c; T(char x):c(x){ std::cout<<c; } ~T(){ std::cout<<c<<'~'; } }; struct B{ T t{'b'}; }; struct L:virtual B{ T u{'l'}; }; struct R:virtual B{ T v{'r'}; R(){ throw 1; } }; struct D:L,R{ T w{'d'}; };
int main(){ try{ D d; } catch(int){ std::cout<<'!'; } return 0; }
