int main(){ std::cout<<std::hash<std::string>{}("a")<<" "<<std::hash<double>{}(1.5)<<" "<<std::hash<std::string>{}("hello world, this")<<" "<<std::hash<int>{}(-1); return 0; }
