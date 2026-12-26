 namespace bank{ enum class Cur{A,B}; class L{ static inline int n=0; public: L(){++n;} static int count(){return n;} }; namespace in{ struct Q{ static int n(){return 7;} static constexpr int k=8;}; } }
int main(){ std::cout<<bank::L::count()<<bank::in::Q::n()<<bank::in::Q::k; using bank::Cur; Cur c=Cur::A; bank::L l; std::cout<<bank::L::count()<<(c==Cur::A); return 0; }
