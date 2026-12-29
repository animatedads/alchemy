int main(){ int* p=static_cast<int*>(std::calloc(3,sizeof(int))); std::cout<<p[2]; std::free(p); return 0; }
