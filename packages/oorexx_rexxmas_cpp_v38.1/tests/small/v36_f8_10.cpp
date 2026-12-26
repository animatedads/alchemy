 template<class T> int h(T&&){return 1;} int h(const int&){return 2;} 
int main(){ int x=1; const int y=2; std::cout<<h(x)<<h(y)<<h(3); return 0; }
