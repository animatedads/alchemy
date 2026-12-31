int main(){ std::istringstream in("a,b,,c"); std::string s; int n = 0; while (std::getline(in, s, ',')) std::cout << ++n << s << ';'; std::cout << in.eof() << in.fail(); return 0; }
