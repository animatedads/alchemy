 struct E{std::string n;int a;}; std::vector<E> v{{"Ann",4},{"Cy",3}};
int main(){ E&& x=E{"q",1}; std::ranges::sort(v,std::greater<>{},&E::a); std::cout<<v[0].n<<x.a; return 0; }
