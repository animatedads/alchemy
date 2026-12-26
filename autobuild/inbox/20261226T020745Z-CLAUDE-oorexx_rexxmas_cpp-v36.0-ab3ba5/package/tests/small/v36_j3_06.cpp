 struct C{ std::string s; C& set(int){ s+="i"; return *this; } C& set(double){ s+="d"; return *this; } C& set(const std::string&){ s+="s"; return *this; } template<class T> C& set(const std::vector<T>&){ s+="v"; return *this; } };
int main(){ C c; c.set(1).set(2.5).set("x"); std::cout<<c.s; return 0; }
