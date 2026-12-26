int main(){ std::string s="hello"; for(auto it=s.begin();it!=s.end();++it) if(*it==108) *it=76; std::cout<<s; auto j=s.begin()+1; *j=69; std::cout<<s; return 0; }
