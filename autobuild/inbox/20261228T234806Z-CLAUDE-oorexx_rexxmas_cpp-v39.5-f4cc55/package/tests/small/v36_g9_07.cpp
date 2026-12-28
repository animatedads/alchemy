 
int main(){ struct T{ std::string_view n; int k; }; std::string s="abc"; T t{s,1}; T u=t; s[1]='-'; std::cout<<t.n<<u.n; std::vector<T> v{{"x",1},{s,2}}; std::cout<<v[1].n; s="xyz"; std::cout<<v[1].n; u=v[0]; std::cout<<u.n; return 0; }
