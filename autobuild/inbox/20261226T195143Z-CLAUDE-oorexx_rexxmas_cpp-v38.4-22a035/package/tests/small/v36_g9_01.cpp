 
int main(){ std::string_view v="  ab  "; v.remove_prefix(2); v.remove_suffix(2); std::cout<<v<<v.size()<<'|'; auto w=v; w.remove_prefix(1); std::cout<<v<<w; v="zz"; std::cout<<v; return 0; }
