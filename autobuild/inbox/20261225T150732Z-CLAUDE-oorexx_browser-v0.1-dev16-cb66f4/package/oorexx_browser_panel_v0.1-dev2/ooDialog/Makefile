CXX ?= g++
REXX_INCLUDE ?= /usr/local/include
NCURSES_LIBS ?= -l:libncursesw.so.6 -l:libtinfo.so.6
CXXFLAGS ?= -std=c++17 -O2 -Wall -Wextra
all: lib/liboodnc.so
lib/liboodnc.so: native/oodnc.cpp native/curses_abi.h native/views.inc native/interaction.inc native/numeric.inc native/bars.inc native/rebar.inc native/colour.inc native/messages.inc native/input.inc native/calendar.inc native/datepicker.inc native/combo.inc native/list.inc
	mkdir -p lib
	$(CXX) $(CXXFLAGS) -fPIC -shared -pthread -I$(REXX_INCLUDE) $< $(NCURSES_LIBS) -o $@
clean:
	rm -rf lib
