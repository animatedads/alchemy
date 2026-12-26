int main(){ auto s=[](const char* f,auto... a){ int n=std::snprintf(nullptr,0,f,a...); std::string r(n,0); std::snprintf(r.data(),n+1,f,a...); return r; }; std::cout<<s("%d+%d",1,2); return 0; }
