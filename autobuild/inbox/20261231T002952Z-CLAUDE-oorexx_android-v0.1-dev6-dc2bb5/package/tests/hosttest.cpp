// Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.  CPL v1.0.
// Architecture: Tom Dyer.  Coding: Claude (Fable 5.2).
// The app's host without Java: hosttest filesDir program [--twice] [--halt] [--dir DIRECTORY] [--arg ARGUMENT] [input lines...]
// Output lines are printed as OUT|text or TRC|text, so a test can tell that
// they came through the exit and not from the C library's stdout.
#include "orxhost.hpp"
#include <stdio.h>
#include <vector>
#include <thread>
#include <chrono>
#include <string.h>
#include <stdlib.h>
#include <unistd.h>
#include <mutex>
#include <sys/socket.h>
#include <netinet/in.h>
#include <arpa/inet.h>

static std::vector<std::string> lines;
static size_t next = 0;

static void out(void *, const char *text, size_t length, bool trace)
{
    printf("%s|%.*s\n", trace ? "TRC" : "OUT", (int)length, text);
    fflush(stdout);
}
static bool in(void *, std::string &line)
{
    if (next >= lines.size()) return false;
    line = lines[next++];
    return true;
}

// ADDRESS ANDROID in the test: the app's commands are printed, others refused
static int cmd(void *, const char *text, size_t length, std::string &reply)
{
    std::string command(text, length);
    printf("CMD|%s\n", command.c_str());
    fflush(stdout);
    std::string verb = command.substr(0, command.find(' '));
    if (verb != "toast" && verb != "prompt" && verb != "title" && verb != "seven") return -3;
    reply = "did " + command;
    return command == "seven" ? 7 : 0;
}

// ---- a stand-in for the app's web view: a browser page behind a TCP port ----
// ORXWEB_BRIDGE=PORT names the port of tests/webbridge.py on this machine.
// A request is one line, "E <hex of the script>" or "N <milliseconds>"; the
// answer is one line of hex ("!" before it: the page raised an error).
static int bridge = -1;
static std::mutex bridgeLock;

static std::string toHex(const char *data, size_t length)
{
    static const char digits[] = "0123456789abcdef";
    std::string out;
    out.reserve(length * 2);
    for (size_t i = 0; i < length; i++)
    {
        out += digits[(unsigned char)data[i] >> 4];
        out += digits[(unsigned char)data[i] & 15];
    }
    return out;
}

static std::string fromHex(const std::string &hex)
{
    std::string out;
    for (size_t i = 0; i + 1 < hex.length(); i += 2)
    {
        out += (char)strtol(hex.substr(i, 2).c_str(), NULL, 16);
    }
    return out;
}

static bool ask(const std::string &request, std::string &answer)
{
    std::lock_guard<std::mutex> guard(bridgeLock);
    if (bridge < 0)
    {
        answer = "no bridge (ORXWEB_BRIDGE is not set)";
        return false;
    }
    std::string line = request + "\n";
    if (write(bridge, line.c_str(), line.length()) != (ssize_t)line.length())
    {
        answer = "the bridge is gone";
        return false;
    }
    std::string got;
    char c;
    while (read(bridge, &c, 1) == 1 && c != '\n')
    {
        got += c;
    }
    bool ok = got.empty() || got[0] != '!';
    answer = fromHex(ok ? got : got.substr(1));
    return ok;
}

static bool webEval(void *, const char *script, size_t length, std::string &result)
{
    return ask("E " + toHex(script, length), result);
}

// One connection serves every Rexx thread, so a wait must not hold it: a
// thread waiting 200 ms for an event would keep another thread's call out,
// again and again.  The wait is made of short asks with the line free between.
static bool webNext(void *, int ms, std::string &record)
{
    auto end = std::chrono::steady_clock::now() + std::chrono::milliseconds(ms);
    for (;;)
    {
        if (ask("N 0", record) && !record.empty()) return true;
        if (std::chrono::steady_clock::now() >= end) return false;
        std::this_thread::sleep_for(std::chrono::milliseconds(4));
    }
}

static void openBridge()
{
    const char *port = getenv("ORXWEB_BRIDGE");
    if (port == NULL) return;
    bridge = socket(AF_INET, SOCK_STREAM, 0);
    struct sockaddr_in address;
    memset(&address, 0, sizeof(address));
    address.sin_family = AF_INET;
    address.sin_port = htons((unsigned short)atoi(port));
    address.sin_addr.s_addr = htonl(INADDR_LOOPBACK);
    if (connect(bridge, (struct sockaddr *)&address, sizeof(address)) != 0)
    {
        printf("BRIDGE|cannot connect to port %s\n", port);
        close(bridge);
        bridge = -1;
    }
}

int main(int argc, char **argv)
{
    if (argc < 3) { fprintf(stderr, "hosttest filesDir program [input...]\n"); return 2; }
    bool halt = false;
    bool twice = false;
    std::string directory, argument;
    for (int i = 3; i < argc; i++)
    {
        if (strcmp(argv[i], "--halt") == 0) halt = true;
        else if (strcmp(argv[i], "--twice") == 0) twice = true;
        else if (strcmp(argv[i], "--dir") == 0 && i + 1 < argc) directory = argv[++i];
        else if (strcmp(argv[i], "--arg") == 0 && i + 1 < argc) argument = argv[++i];
        else lines.push_back(argv[i]);
    }
    std::string missing = orxhost_prepare(argv[1]);
    if (!missing.empty()) { printf("PREPARE|%s\n", missing.c_str()); return 3; }
    openBridge();
    OrxHostIO io = { out, in, cmd, webEval, webNext, NULL };
    std::thread killer;
    if (halt) killer = std::thread([] { std::this_thread::sleep_for(std::chrono::milliseconds(700)); orxhost_halt(); });
    std::string result;
    int rc = orxhost_run(argv[2], directory.c_str(), argument.c_str(), io, result);
    if (halt) killer.join();
    printf("RC|%d\nRESULT|%s\n", rc, result.c_str());
    if (twice)
    {
        // a second run in the same process: the app starts programs again
        std::string again;
        int rc2 = orxhost_run(argv[2], directory.c_str(), argument.c_str(), io, again);
        printf("RC2|%d\n", rc2);
    }
    return 0;
}
