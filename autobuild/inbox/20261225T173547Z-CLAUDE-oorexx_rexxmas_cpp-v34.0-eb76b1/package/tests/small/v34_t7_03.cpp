int main(){ char* p=new char[6]; std::memcpy(p,"rex",3); std::memcpy(p+3,"ma",3); std::cout<<p; delete[] p; return 0; }
