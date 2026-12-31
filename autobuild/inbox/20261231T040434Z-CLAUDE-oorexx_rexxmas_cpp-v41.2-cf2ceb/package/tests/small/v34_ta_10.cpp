 struct T{~T(){std::cout<<std::uncaught_exceptions();}};
int main(){ std::cout<<std::uncaught_exceptions(); try{ T t; throw 1; }catch(int){ std::cout<<std::uncaught_exceptions(); } return 0; }
