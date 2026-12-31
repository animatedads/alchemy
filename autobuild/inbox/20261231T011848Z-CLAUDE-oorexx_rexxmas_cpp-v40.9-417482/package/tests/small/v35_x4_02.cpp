 template<class T> class Q{ std::vector<T> c; public: auto begin()const{return c.cbegin();} bool operator==(const Q&)const=default; };
int main(){ Q<int> q,r; std::cout<<(q==r); return 0; }
