int main(){ char b[8]="ab"; std::string s="x"; s+=b; std::cout<<s; s=b; std::cout<<s<<s.size(); return 0; }
