 template<class T> concept Printable=requires(std::ostream& o,const T& t){ o<<t; }; template<Printable T> void show(const T& t){std::cout<<"p"<<t;} template<class T> requires(!Printable<T>) void show(const T& t){std::cout<<"n";}
int main(){ show(3); show(std::vector<int>{1,2}); show(std::string("s")); return 0; }
