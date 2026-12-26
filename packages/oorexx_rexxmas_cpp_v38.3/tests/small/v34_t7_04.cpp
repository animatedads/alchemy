int main(){ const char* s="hello"; char* p=new char[6]; std::copy(s,s+6,p); std::cout<<p; std::copy(p,p+6,p); delete[] p; return 0; }
