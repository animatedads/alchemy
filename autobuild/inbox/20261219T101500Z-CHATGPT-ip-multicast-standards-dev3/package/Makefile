CXX ?= g++
OOREXX_ROOT ?= /usr/local
CPPFLAGS += -I$(OOREXX_ROOT)/include
CXXFLAGS += -O2 -std=c++17 -Wall -Wextra -Werror -fPIC
LDFLAGS += -shared
all: lib/liboorexx_ip_multicast_native.so
lib/liboorexx_ip_multicast_native.so: native/ip_multicast_rexx_native.cpp | lib
	$(CXX) $(CPPFLAGS) $(CXXFLAGS) $(LDFLAGS) -o $@ $<
lib:
	mkdir -p lib
clean:
	rm -f lib/liboorexx_ip_multicast_native.so
.PHONY: all clean
