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
int main(){vector<int> v{1,2,2,3,2}; v.erase(remove(v.begin(),v.end(),2),v.end()); for(int x:v)cout<<x; v.insert(v.begin(),9); cout<<v.front()<<v.back(); return 0;}
