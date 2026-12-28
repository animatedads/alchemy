 namespace bank{ namespace in{ struct Q{ static int n(){return 7;} static constexpr int k=8;}; } }
int main(){ std::cout<<bank::in::Q::n()<<bank::in::Q::k; return 0; }
