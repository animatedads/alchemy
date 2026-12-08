CXX ?= g++
OOREXX_INCLUDE ?= /usr/local/include
CXXFLAGS ?= -O2 -Wall -Wextra -Werror -std=c++11 -fPIC
all: libdns_lab_udp6.so libdns_lab_stream.so
libdns_lab_udp6.so: dns_lab_udp6.cpp
	$(CXX) $(CXXFLAGS) -I$(OOREXX_INCLUDE) -shared $< -o $@
libdns_lab_stream.so: dns_lab_stream.cpp
	$(CXX) $(CXXFLAGS) -I$(OOREXX_INCLUDE) -shared $< -o $@
clean:
	rm -f libdns_lab_udp6.so libdns_lab_stream.so libdns_lab_crypto.so libdns_lab_signer.so
# Optional signed-zone qualification provider only.
libdns_lab_crypto.so: dns_lab_crypto.cpp
	$(CXX) $(CXXFLAGS) -I$(OOREXX_INCLUDE) -shared $< -o $@ -lcrypto
libdns_lab_signer.so: dns_lab_signer.cpp
	$(CXX) $(CXXFLAGS) -I$(OOREXX_INCLUDE) -shared $< -o $@ -lcrypto
