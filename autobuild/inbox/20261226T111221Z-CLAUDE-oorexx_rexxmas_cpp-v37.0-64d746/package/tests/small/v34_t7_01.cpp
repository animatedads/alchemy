int main(){ char* p=new char[3]; char* q=nullptr; p[0]='a'; p[1]=0; std::swap(p,q); std::cout<<q<<(p==nullptr); delete[] q; return 0; }
