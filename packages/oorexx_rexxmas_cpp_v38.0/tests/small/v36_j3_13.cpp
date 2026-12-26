 
int main(){ std::string s="hello"; auto it=std::find(s.begin(),s.end(),'l'); std::cout<<it-s.begin()<<std::string(it,s.end()); s.insert(it,'X'); std::cout<<s; s.replace(0,2,"J"); std::cout<<s<<s.substr(2,2); s.erase(std::remove(s.begin(),s.end(),'l'),s.end()); std::cout<<s; return 0; }
