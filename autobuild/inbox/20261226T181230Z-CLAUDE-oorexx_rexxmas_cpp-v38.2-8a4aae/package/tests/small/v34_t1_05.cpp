 struct E{std::string n;int a;}; std::vector<E> v{{"Ann",4},{"Cy",3}};
int main(){ auto it=std::ranges::find(v,"Cy",&E::n); std::cout<<it-v.begin(); return 0; }
