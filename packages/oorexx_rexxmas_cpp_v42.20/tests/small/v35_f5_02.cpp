 struct B{int size()const{return 2;}}; template<class T> concept Sized=requires(const T& t){ {t.size()}->std::convertible_to<std::size_t>; }; template<class T> concept Has=requires{ typename T::value_type; };
int main(){ std::cout<<Sized<std::string><<Sized<int><<Sized<std::vector<int>><<Sized<B><<Has<std::vector<int>><<Has<int>; return 0; }
