#include <iostream>
#include <vector>
#include <string>
#include <map>
#include <set>
#include <algorithm>
#include <memory>
#include <optional>
#include <functional>
#include <numeric>
#include <iomanip>
#include <stdexcept>
#include <queue>
#include <stack>
#include <sstream>
#include <bitset>
#include <variant>
using namespace std;
int main(){map<string,int> m; m["b"]=2; m["a"]=1; if(m["z"]==0) cout<<m.size(); for(auto&p:m) cout<<p.first<<p.second; return 0;}
