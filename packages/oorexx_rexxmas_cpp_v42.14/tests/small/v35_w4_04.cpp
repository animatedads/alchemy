 struct Node{ int v; }; struct A{ struct Node{ double q=1.5; }; enum class State{ Off,On }; double g(){ Node n; return n.q; } }; struct B{ enum class State{ Off=4,On }; };
int main(){ std::cout<<Node{4}.v<<A{}.g(); A::State s=A::State::On; B::State t=B::State::Off; std::cout<<int(s)<<int(t)<<(s==A::State::On); return 0; }
