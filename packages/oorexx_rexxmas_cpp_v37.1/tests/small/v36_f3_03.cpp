 namespace bank{ enum class Cur{A,B}; class L{ static inline int n=0; public: L(){++n;} static int count(){return n;} }; }
int main(){ using bank::Cur; std::cout<<bank::L::count(); return 0; }
