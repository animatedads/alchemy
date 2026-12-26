int board[4][4];
int main(){ for(int i=0;i<16;++i) board[i/4][i%4]=i*i; std::cout<<board[3][3]; return 0; }
