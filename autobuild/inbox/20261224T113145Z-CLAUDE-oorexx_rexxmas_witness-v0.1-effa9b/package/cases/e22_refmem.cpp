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
int&f(vector<int>&v){return v[0];} int main(){vector<int> v{1,2}; f(v)=8; int x=v[0]; int&r=x; r=3; cout<<v[0]<<x; auto y=r; y=5; cout<<x; return 0;}
