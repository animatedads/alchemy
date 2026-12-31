 template<class T> struct Pr{static void show(){std::cout<<"one ";}}; template<class A,class B> struct Pr<std::pair<A,B>>{static void show(){std::cout<<"pair "; Pr<A>::show(); Pr<B>::show();}};
int main(){ Pr<std::pair<int,char>>::show(); Pr<int>::show(); return 0; }
