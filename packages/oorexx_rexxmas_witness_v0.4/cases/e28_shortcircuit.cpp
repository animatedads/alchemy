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
int c=0; bool t(){c++;return true;} int main(){bool a=t()||t(); bool b=!t()&&t(); cout<<c<<a<<b; int x=5; x+=x++ > 4 ? 1 : 2; return 0;}
