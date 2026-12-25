#include <iostream>
#include <vector>
#include <stdexcept>
enum Op{ PUSH, ADD, MUL, DUP, JNZ, SUB, OUT, HALT };
struct Ins{ Op op; int arg; };
struct VM{ std::vector<int> st; int pop(){ if(st.empty()) throw std::underflow_error("empty stack"); int v=st.back(); st.pop_back(); return v; } int run(const std::vector<Ins>& code){ int pc=0,n=0; while(true){ const Ins& i=code[pc++]; n++; switch(i.op){ case PUSH: st.push_back(i.arg); break; case ADD: { int b=pop(),a=pop(); st.push_back(a+b); break; } case SUB: { int b=pop(),a=pop(); st.push_back(a-b); break; } case MUL: { int b=pop(),a=pop(); st.push_back(a*b); break; } case DUP: st.push_back(st.back()); break; case JNZ: if(pop()) pc=i.arg; break; case OUT: std::cout<<pop()<<" "; break; case HALT: return n; } } } };
int main(){ VM m; std::vector<Ins> c={{PUSH,3},{DUP,0},{OUT,0},{PUSH,1},{SUB,0},{DUP,0},{JNZ,1},{HALT,0}}; std::cout<<m.run(c)<<" "; try{ VM b; b.run({{ADD,0}}); }catch(const std::exception& e){ std::cout<<e.what()<<"\n"; } return 0; }
