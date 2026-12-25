int main(){ std::string r(3,' '); std::snprintf(r.data(),4,"%d",123); std::cout<<r; std::snprintf(&r[0],r.size()+1,"%d",45); std::cout<<(int)r[2]; return 0; }
