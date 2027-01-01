using namespace std; int main(){ vector<pair<int,string>> v{{1,"a"},{2,"b"}}; cout<<erase_if(v,[](const auto& p){return p.first==1;})<<v[0].second; }
