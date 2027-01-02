template<class T> struct C{ static int n; C(){ ++n; } int get(){ return n; } }; template<class T> int C<T>::n=0;
int main(){ C<int> a,b; C<double> c; std::cout<<C<int>::n<<C<double>::n<<a.get(); return 0; }
