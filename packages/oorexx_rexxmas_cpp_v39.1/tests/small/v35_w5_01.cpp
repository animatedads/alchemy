 template<class T> class L{ T h; public: void push(T x){ h=x; } class iterator{ T* p; public: explicit iterator(T* q):p(q){} T& operator*() const { return *p; } }; iterator begin(){ return iterator(&h); } };
int main(){ L<int> l; l.push(3); L<int>::iterator k=l.begin(); std::cout<<*k; return 0; }
