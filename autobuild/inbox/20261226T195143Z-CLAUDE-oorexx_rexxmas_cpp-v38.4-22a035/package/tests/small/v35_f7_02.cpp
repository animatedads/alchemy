 template<class T> struct Pr{static void show(){std::cout<<"one ";} static int k(){return 1;}}; template<> struct Pr<char>{};
int main(){ Pr<int>::show(); std::cout<<Pr<int>::k(); return 0; }
