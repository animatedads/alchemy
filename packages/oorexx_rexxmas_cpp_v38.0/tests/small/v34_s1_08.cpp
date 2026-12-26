int main(){ std::stringstream ss("a,b,,c"); std::string t; while(std::getline(ss,t,(char)44)) std::cout<<"["<<t<<"]"; return 0; }
