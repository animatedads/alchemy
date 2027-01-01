 namespace bank{ class L{ static inline int n=0; public: L(){++n;} static int count(){return n;} }; }
int main(){ std::cout<<bank::L::count(); return 0; }
