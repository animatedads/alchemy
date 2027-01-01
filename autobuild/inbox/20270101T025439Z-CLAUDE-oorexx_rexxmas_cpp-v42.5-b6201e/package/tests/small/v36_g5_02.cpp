 std::vector<int> w(std::string_view p){ std::vector<int> o; std::string path(p); o.push_back(path.size()); return o; }
int main(){ std::cout<<w("te").size(); return 0; }
