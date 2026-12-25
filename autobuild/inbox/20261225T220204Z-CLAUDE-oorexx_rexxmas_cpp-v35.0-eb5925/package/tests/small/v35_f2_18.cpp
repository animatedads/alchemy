 template<class T> struct N{static int count;}; template<class T> int N<T>::count=0; template<class T> struct N<T*>{static inline int count=5;};
int main(){ N<int>::count=3; N<int*>::count+=2; N<char>::count++; std::cout<<N<int>::count<<N<int*>::count<<N<char>::count; return 0; }
