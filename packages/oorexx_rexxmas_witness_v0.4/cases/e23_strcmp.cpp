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
int main(){string a="abc",b="abd"; cout<<(a<b)<<a.compare(b)<<a+b<<a.find("z")%7; cout<<(a.find("z")==string::npos); a[0]=65; cout<<a; return 0;}
