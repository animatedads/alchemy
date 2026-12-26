 template<bool B> struct C{static int f(){return 1;}}; template<> struct C<false>{static int f(){return 2;}};
int main(){ std::cout<<C<true>::f()<<C<false>::f()<<C<(3>2)>::f(); return 0; }
