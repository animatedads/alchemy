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
int f(int a,int b=2,int c=3){return a*100+b*10+c;} int main(){cout<<f(1)<<f(1,5); enum E{A,B=4,C}; cout<<C; switch(B){case A:cout<<"a";case B:cout<<"b";case C:cout<<"c";break;default:cout<<"d";} return 0;}
