// Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.  CPL v1.0.
// Architecture: Tom Dyer.  Coding: Claude (Fable 5.2).
// The app's host without Java: hosttest filesDir program [--twice] [--halt] [input lines...]
// Output lines are printed as OUT|text or TRC|text, so a test can tell that
// they came through the exit and not from the C library's stdout.
#include "orxhost.hpp"
#include <stdio.h>
#include <vector>
#include <thread>
#include <chrono>
#include <string.h>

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

int main(int argc, char **argv)
{
    if (argc < 3) { fprintf(stderr, "hosttest filesDir program [input...]\n"); return 2; }
    bool halt = false;
    bool twice = false;
    for (int i = 3; i < argc; i++)
    {
        if (strcmp(argv[i], "--halt") == 0) halt = true;
        else if (strcmp(argv[i], "--twice") == 0) twice = true;
        else lines.push_back(argv[i]);
    }
    std::string missing = orxhost_prepare(argv[1]);
    if (!missing.empty()) { printf("PREPARE|%s\n", missing.c_str()); return 3; }
    OrxHostIO io = { out, in, cmd, NULL };
    std::thread killer;
    if (halt) killer = std::thread([] { std::this_thread::sleep_for(std::chrono::milliseconds(700)); orxhost_halt(); });
    std::string result;
    int rc = orxhost_run(argv[2], io, result);
    if (halt) killer.join();
    printf("RC|%d\nRESULT|%s\n", rc, result.c_str());
    if (twice)
    {
        // a second run in the same process: the app starts programs again
        std::string again;
        int rc2 = orxhost_run(argv[2], io, again);
        printf("RC2|%d\n", rc2);
    }
    return 0;
}
