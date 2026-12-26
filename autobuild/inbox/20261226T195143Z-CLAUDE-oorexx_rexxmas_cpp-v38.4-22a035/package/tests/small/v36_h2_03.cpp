 
int main(){ std::string* p=static_cast<std::string*>(::operator new(3*sizeof(std::string))); new(p) std::string("ab"); new(p+1) std::string(2,'c'); std::cout<<p[0]<<*(p+1); p[0].~basic_string(); std::destroy_at(p+1); ::operator delete(p); return 0; }
