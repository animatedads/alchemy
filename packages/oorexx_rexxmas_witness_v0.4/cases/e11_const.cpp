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
struct S{int n=3; int g()const{return n;}}; int main(){const S s; cout<<s.g(); const int k=4; int a[k]={1}; cout<<a[3]; return 0;}
