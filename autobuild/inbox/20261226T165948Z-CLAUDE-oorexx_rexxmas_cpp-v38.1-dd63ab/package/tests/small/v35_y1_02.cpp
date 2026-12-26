int main(){ auto post=[&](int in,std::string n,std::function<void()> f={}){ std::cout<<in<<n<<(f?1:0); }; post(1,"a"); post(2,"b",[&]{}); return 0; }
