// Prefer system headers. This fallback targets standard Linux ncursesw ABI 6.
#if __has_include(<ncursesw/curses.h>)
#include <ncursesw/curses.h>
#else
#include <cstdio>
#include <cwchar>
extern "C" {
struct _win_st; typedef _win_st WINDOW;
struct screen; typedef screen SCREEN;
extern WINDOW *stdscr;
SCREEN *newterm(const char*,FILE*,FILE*); void delscreen(SCREEN*);
typedef unsigned int mmask_t;
struct MEVENT {short id;int x,y,z;mmask_t bstate;};
mmask_t mousemask(mmask_t,mmask_t*); int mouseinterval(int); int getmouse(MEVENT*);
int endwin(); int cbreak(); int noecho(); int keypad(WINDOW*,bool);
int curs_set(int); int getmaxx(const WINDOW*); int getmaxy(const WINDOW*);
void wtimeout(WINDOW*,int); int wget_wch(WINDOW*,wint_t*);
int werase(WINDOW*); int wrefresh(WINDOW*); int wmove(WINDOW*,int,int);
int waddnwstr(WINDOW*,const wchar_t*,int);
bool has_colors(); int start_color(); int use_default_colors(); int init_pair(short,short,short);
extern int COLORS, COLOR_PAIRS;
int wattr_set(WINDOW*,unsigned,short,void*);
int wattr_on(WINDOW*,unsigned,void*); int wattr_off(WINDOW*,unsigned,void*);
}
#define ERR (-1)
#define KEY_CODE_YES 256
#define KEY_DOWN 258
#define KEY_UP 259
#define KEY_LEFT 260
#define KEY_RIGHT 261
#define KEY_HOME 262
#define KEY_NPAGE 338
#define KEY_PPAGE 339
#define KEY_BACKSPACE 263
#define KEY_DC 330
#define KEY_ENTER 343
#define KEY_BTAB 353
#define KEY_END 360
#define KEY_RESIZE 410
#define KEY_MOUSE 409
#define KEY_F(n) (264+(n))
#define BUTTON1_RELEASED 1u
#define BUTTON1_PRESSED 2u
#define BUTTON3_RELEASED (1u<<10)
#define BUTTON3_PRESSED (2u<<10)
#define BUTTON3_CLICKED (4u<<10)
#define BUTTON3_DOUBLE_CLICKED (8u<<10)
#define REPORT_MOUSE_POSITION (1u<<28)
#define BUTTON1_CLICKED 4u
#define BUTTON1_DOUBLE_CLICKED 8u
#define ALL_MOUSE_EVENTS 0x0fffffffu
#define A_UNDERLINE (1u<<17)
#define A_ITALIC (1u<<31)
#define A_REVERSE (1u<<18)
#define A_DIM (1u<<20)
#define A_BOLD (1u<<21)
#endif

#ifndef A_ITALIC
#define A_ITALIC 0u
#endif
