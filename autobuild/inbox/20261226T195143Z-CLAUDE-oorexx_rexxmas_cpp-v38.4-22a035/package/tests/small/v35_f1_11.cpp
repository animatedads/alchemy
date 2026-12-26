 template<class T> struct H{int operator()(T x)const{return 1;}}; template<> struct H<int*>{int operator()(int* x)const{return x?2:3;}};
int main(){ std::cout<<(H<int*>{}(nullptr))<<H<int>{}(3); return 0; }
