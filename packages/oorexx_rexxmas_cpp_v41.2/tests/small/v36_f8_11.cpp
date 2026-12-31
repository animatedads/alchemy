 template<class T> int h(T&){return 1;} template<class T> int h(T&&){return 2;}
int main(){ int x=1; std::cout<<h(x)<<h(3)<<h(2.5); return 0; }
