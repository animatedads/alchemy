int main(){ std::set<int> w{5}; int k=2; if(k==3||(k==2&&w.count(5))) std::cout<<"y"; if(k==2&&w.size()) std::cout<<"z"; bool b=w.size()&&k; std::cout<<b<<(k&&5)<<(!k||w.count(4)); return 0; }
