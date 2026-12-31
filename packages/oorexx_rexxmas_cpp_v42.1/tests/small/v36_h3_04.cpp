 
int main(){ int* p=new int(3); int* q=new int[2]{1,2}; auto r=new std::string("ab"); auto t=new std::pair<int,int>{1,2}; std::cout<<*p<<q[1]<<*r<<t->second; delete p; delete[] q; delete r; delete t; return 0; }
