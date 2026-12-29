 struct Tok{ enum Kind{Num,Op} kind; union{double num; char op;}; };
int main(){ Tok t{Tok::Num,{}}; t.num=2.5; std::cout<<t.num; Tok u; u.kind=Tok::Op; u.op='+'; std::cout<<u.op<<(u.kind==Tok::Op); return 0; }
