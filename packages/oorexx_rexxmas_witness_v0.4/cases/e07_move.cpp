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
int main(){vector<int> a{1,2,3}; vector<int> b=std::move(a); cout<<b.size()<<a.size(); string s="hi"; string t=std::move(s); cout<<t; return 0;}
