int main(){ std::cout<<std::hash<int>{}(3)<<std::hash<char>()('a')<<(std::hash<std::string>{}("a")==std::hash<std::string>{}(std::string("a"))); std::hash<int> h; std::cout<<h(5); return 0; }
