int main(){ std::vector<char> v(4); std::snprintf(v.data(),v.size(),"%s","hello"); std::cout<<v.data(); return 0; }
