struct B{ static int k; }; int B::k=4; struct D:B{};
int main(){ std::cout<<B::k<<D::k<<D().k; D::k=9; std::cout<<B::k; return 0; }
