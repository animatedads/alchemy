int main(){ int g[2][2]={{1,2},{3,4}},h[2][2]; memcpy(h,g,sizeof g); std::cout<<h[1][0]; memcpy(h[0],g[1],sizeof g[1]); std::cout<<h[0][1]; return 0; }
