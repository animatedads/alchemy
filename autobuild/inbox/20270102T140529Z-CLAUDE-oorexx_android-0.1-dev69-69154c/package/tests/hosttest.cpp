#include <sstream>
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

// ---- a stand-in for the device and its views: it keeps what it is told ----
// Enough of the app's NativeViews (Java) to test android.cls here: the same
// operations by name, a text and a state a view, and click events for views
// that asked for them.  ANDROIDFAKE=1 turns it on; each batch is printed.
#include <map>
#include <algorithm>
#include <deque>
struct FakeView { std::string kind, text, picture; std::vector<std::string> items; int selected = 0, value = 0, drawn = 0; int from = 0, to = 0, line = 0; std::map<std::string, std::string> rules; bool checked = false, wantsClick = false, wantsChange = false, wantsSelect = false, wantsFocus = false; };
static std::map<std::string, FakeView> fakeViews;
static std::deque<std::string> fakeEvents;
static std::deque<std::string> fakeAnswers;   // the buttons a test will press in message boxes, in order
static std::string fakeFocused;   // the view that has the focus
static std::map<std::string, int> fakeImages;
static std::map<std::string, int> fakeSounds;
static std::string fakeIntent, fakeWaitingIntent;
static std::map<std::string, std::string> fakePermissions, fakeAccess;
static bool fakeIntentsWanted = false;
static std::mutex fakeLock;
static std::string fakeClipboard;

static std::vector<std::string> split(const std::string &text, char separator)
{
    std::vector<std::string> parts;
    size_t from = 0;
    for (;;)
    {
        size_t at = text.find(separator, from);
        parts.push_back(text.substr(from, at == std::string::npos ? std::string::npos : at - from));
        if (at == std::string::npos) break;
        from = at + 1;
    }
    return parts;
}

static std::string fakeOperation(const std::vector<std::string> &f)
{
    const std::string &op = f[0];
    auto field = [&](size_t i) { return i < f.size() ? f[i] : std::string(); };
    if (op == "device.info") return "sdk=28\nrelease=9\nappVersion=stand-in\nmodel=hosttest\nmanufacturer=none\nabi=x86_64\nlocale=en-GB\ndensity=2\nwidthPx=800\nheightPx=1200\ntimezone=Europe/London\nfilesDir=/tmp\ncacheDir=/tmp";
    if (op == "view.place" && fakeViews.count(field(1))) { fakeViews[field(1)].rules["place"] = field(2) + " " + field(3) + " " + field(4) + " " + field(5); return ""; }
    if (op == "device.toast" || op == "device.back" || op == "device.title" || op == "device.keys" || op == "root.clear" || op == "view.place" || op == "view.enable"
        || op == "view.show" || op == "view.font" || op == "view.color" || op == "root.color" || op == "device.keyboard")
    { if (op == "root.clear") { fakeViews.clear(); fakeImages.clear(); fakeIntentsWanted = false; } return ""; }
    // the screen: 800 by 1000 pixels, or ANDROIDFAKE_ROOT ("720 1360"), or what a test set last
    static std::string fakeRoot = getenv("ANDROIDFAKE_ROOT") ? getenv("ANDROIDFAKE_ROOT") : "800 1000";
    if (op == "test.root") { fakeRoot = field(1) + " " + field(2); fakeEvents.push_back(std::string("0\x1f") + "resize" + "\x1f" + fakeRoot); return ""; }
    if (op == "root.size") return fakeRoot;
    // a dialog is answered at once with its first button; a file request with no file
    if (op == "test.answer") { fakeAnswers.push_back(field(1) + "\x1f" + field(2)); return ""; }
    if (op == "device.dialog") {
        int pressed = 1;
        std::string typed = field(7).empty() ? std::string() : field(7).substr(1);
        if (!fakeAnswers.empty()) {
            std::string wanted = fakeAnswers.front().substr(0, fakeAnswers.front().find('\x1f'));
            std::string given = fakeAnswers.front().substr(wanted.length() + 1);
            if (!given.empty()) typed = given;
            for (int i = 0; i < 3; i++) {
                std::string label = field(4 + i);
                label.erase(std::remove(label.begin(), label.end(), '&'), label.end());
                if (label == wanted) pressed = i + 1;
            }
            fakeAnswers.pop_front();
        }
        fakeEvents.push_back(std::string("0\x1f") + "dialog" + "\x1f" + field(1) + " " + std::to_string(pressed)
            + (field(7).empty() ? std::string() : " " + typed));
        return "";
    }
    if (op == "device.menu") return "";
    if (op == "device.date") { fakeEvents.push_back(std::string("0\x1f") + "date" + "\x1f" + field(1) + " 2027-01-02"); return ""; }
    if (op == "device.time") { fakeEvents.push_back(std::string("0\x1f") + "time" + "\x1f" + field(1) + " 14:45"); return ""; }
    if (op == "view.popup" && !fakeAnswers.empty()) {     // an answer that names an entry of this menu chooses it
        std::string wanted = fakeAnswers.front().substr(0, fakeAnswers.front().find('\x1f'));
        for (size_t i = 3; i < f.size(); i++) if (f[i] == wanted) {
            fakeAnswers.pop_front();
            fakeEvents.push_back(std::string("0\x1f") + "popup" + "\x1f" + field(2) + " " + std::to_string(i - 2));
            return "";
        }
    }
    if (op == "view.popup") { fakeEvents.push_back(std::string("0\x1f") + "popup" + "\x1f" + field(2) + " 1"); return ""; }
    // permissions (DeviceAccess): test.permission NAME granted(1/0) rationale(1/0) answer(1/0: what the person will press)
    // test.access WORD VALUE: allfiles (1, 0, -), location (1, 0, -), contacts (the event's text), place (the event's text)
    if (op == "test.permission") { fakePermissions[field(1)] = field(2) + field(3) + field(4); return ""; }
    if (op == "test.access") { fakeAccess[field(1)] = field(2); return ""; }
    if (op == "app.package") return "com.rasenfalcon.oorexx";
    if (op == "permission.check") { auto p = fakePermissions.find(field(1)); std::string v = p == fakePermissions.end() ? "000" : p->second; return std::string(1, v[0]) + " 1 " + v[1]; }
    if (op == "permission.allfiles") return fakeAccess.count("allfiles") ? fakeAccess["allfiles"] : "0";
    if (op == "location.on") return fakeAccess.count("location") ? fakeAccess["location"] : "1";
    if (op == "storage.folders") return "/storage/emulated/0\n/storage/1234-5678";
    if (op == "permission.ask")
    {
        std::string answer = field(1);
        for (size_t i = 2; i < f.size(); i++) { std::string &v = fakePermissions[f[i]]; if (v.size() < 3) v = "000"; if (v[2] == '1') v[0] = '1'; answer += std::string(" ") + v[0]; }
        fakeEvents.push_back(std::string("0\x1f") + "permission" + "\x1f" + answer);
        return "";
    }
    if (op == "contacts.read") { fakeEvents.push_back(std::string("0\x1f") + "contacts" + "\x1f" + field(1) + " " + fakeAccess["contacts"]); return ""; }
    if (op == "location.get") { fakeEvents.push_back(std::string("0\x1f") + "location" + "\x1f" + field(1) + " " + fakeAccess["place"]); return ""; }
    // an intent: kept for a test to read back (device.lastintent, the stand-in's own); one that wants a
    // result gets RESULT_OK with a data URI and one extra; the action "none.such" finds no app
    if (op == "device.intent")
    {
        if (field(2) == "none.such") return std::string("\x01") + "device.intent: no app on this device takes the intent none.such";
        fakeIntent = field(2) + "|" + field(3) + "|" + field(4) + "|" + field(5) + "|" + field(6) + "|" + field(7);
        if (!field(1).empty()) fakeEvents.push_back(std::string("0\x1f") + "activity" + "\x1f" + field(1) + " -1\ncontent://stand-in/1\nanswer=yes it did");
        return "";
    }
    if (op == "app.name") return "ooRexx";
    // what the camera would see and what stands in a picture: set by test.access "scan" and "picture"
    if (op == "scan.open") { fakeEvents.push_back(std::string("0\x1f") + "scanned" + "\x1f" + field(1) + " " + fakeAccess["scan"]); return ""; }
    if (op == "scan.file") return fakeAccess["picture"];
    if (op == "file.hand")       // (the stand-in hands over the file itself; a PDF is the one type it knows by name)
    {
        std::string path = field(1); FILE *f = fopen(path.c_str(), "rb");
        if (!f) return std::string("\x01") + "file.hand: the file " + path + " cannot be read";
        fseek(f, 0, SEEK_END); long size = ftell(f); fclose(f);
        std::string name = path.substr(path.rfind('/') + 1);
        bool pdf = name.size() > 4 && name.substr(name.size() - 4) == ".pdf";
        return "content://stand-in.handed/key/" + name + "\t" + (pdf ? "application/pdf" : "text/plain") + "\t" + std::to_string(size);
    }
    if (op == "device.lastintent") return fakeIntent;
    // a program registers for arriving intents; the stand-in's own "device.arrive" makes one arrive
    // (as another app's share would): it waits if no program has registered, as in the app
    if (op == "device.intents")
    {
        fakeIntentsWanted = field(1) == "1";
        if (fakeIntentsWanted && !fakeWaitingIntent.empty()) { fakeEvents.push_back(std::string("0\x1f") + "intent" + "\x1f" + fakeWaitingIntent); fakeWaitingIntent.clear(); }
        return "";
    }
    if (op == "device.arrive")
    {
        std::string record = field(1);
        for (size_t i = 0; i < record.size(); i++) if (record[i] == '|') record[i] = '\x1c';
        if (fakeIntentsWanted) fakeEvents.push_back(std::string("0\x1f") + "intent" + "\x1f" + record);
        else fakeWaitingIntent = record;
        return "";
    }
    if (op == "device.pick") { fakeEvents.push_back(std::string("0\x1f") + "picked" + "\x1f" + field(1) + " "); return ""; }
    if (op == "clipboard.set") { fakeClipboard = field(1); return ""; }
    if (op == "clipboard.get") return fakeClipboard;
    if (op == "text.measure")
    {
        double size = atof(field(1).c_str()); if (size <= 0) size = 14;
        return std::to_string((long)(field(2).length() * size * 1.1)) + " " + std::to_string((long)(size * 2.4));
    }
    if (op == "sound.start" || op == "sound.end") { fakeSounds.clear(); return ""; }
    if (op == "sound.load")
    {
        FILE *f = fopen(field(2).c_str(), "rb");
        if (!f) return std::string("\x01") + "the sound file " + field(2) + " cannot be read";
        fclose(f); fakeSounds[field(1)] = 1; return "";
    }
    if (op == "sound.play" || op == "sound.loop" || op == "sound.stop")
    {
        if (!fakeSounds.count(field(1))) return std::string("\x01") + "no sound is called " + field(1);
        printf("SOUND|%s %s %s %s\n", op.c_str(), field(1).c_str(), field(2).c_str(), field(3).c_str()); return "";
    }
    if (op == "sound.unload") { fakeSounds.erase(field(1)); return ""; }
    if (op == "sound.music") { printf("SOUND|%s %s %s\n", op.c_str(), field(1).c_str(), field(2).c_str()); return ""; }
    if (op == "device.vibrate") { printf("SOUND|%s %s\n", op.c_str(), field(1).c_str()); return ""; }
    if (op == "image.put") { fakeImages[field(1)] = 1; return "1 8 8"; }
    if (op == "image.has") return fakeImages.count(field(1)) ? "1" : "0";
    if (op == "view.new") { FakeView v; v.kind = field(2); v.rules["parent"] = field(3); fakeViews[field(1)] = v; return ""; }
    if (fakeViews.find(field(1)) == fakeViews.end()) return std::string("\x01") + "there is no view " + field(1);
    FakeView &v = fakeViews[field(1)];
    if (op == "view.text")
    {
        v.text = field(2); v.from = v.to = 0;
        // (only an edit box tells a new text: a check box's words are not its state)
        if (v.wantsChange && v.rules["quiet"] != "1" && (v.kind == "edit" || v.kind == "memo")) fakeEvents.push_back(field(1) + "\x1f" + "change" + "\x1f" + v.text);
        return "";
    }
    if (op == "view.get")
    {
        if (field(2) == "text") return v.text;
        if (field(2) == "size") return "100 40";
        if (field(2) == "rowplace" || field(2) == "rowat") return "";
        if (field(2) == "selection") return std::to_string(v.from) + " " + std::to_string(v.to);
        if (field(2) == "toprow") return std::to_string(std::max(1, v.line));
        if (field(2) == "firstline") return std::to_string(v.line);
        if (field(2).compare(0, 5, "rule.") == 0) return v.rules[field(2).substr(5)];   // (the stand-in's own: what view.edit was told)
        if (field(2) == "checked") return v.checked ? "1" : "0";
        if (field(2) == "selected") return std::to_string(v.selected);
        if (field(2) == "value") return std::to_string(v.value);
        if (field(2) == "pixel") return v.drawn > 0 ? "#ff000000" : "#ffffffff";
        return std::string("\x01") + "view.get does not know " + field(2);
    }
    if (op == "view.edit")
    {
        if (v.kind != "edit" && v.kind != "memo") return std::string("\x01") + "not an edit box: " + field(2);
        std::string value = field(3), word = value.substr(0, value.find(' '));
        int number = value.find(' ') == std::string::npos ? 0 : atoi(value.c_str() + value.find(' ') + 1);
        if (field(2) == "selection") { v.from = atoi(word.c_str()); v.to = number; }
        else if (field(2) == "scroll")
        {
            int most = (int)std::count(v.text.begin(), v.text.end(), '\n');
            if (word == "caret") v.line = (int)std::count(v.text.begin(), v.text.begin() + std::min((size_t)v.to, v.text.length()), '\n');
            else v.line = std::max(0, std::min(most, v.line + number * (word == "pages" ? 3 : 1)));
        }
        else v.rules[field(2)] = value;
        return "";
    }
    if (op == "view.columns" || op == "view.rows")
    {
        if (v.kind != "table") return std::string("\x01") + "view " + field(1) + " is not a table";
        if (op == "view.rows") v.items.assign(f.begin() + 2, f.end());
        return "";
    }
    if (op == "view.items") { v.items.assign(f.begin() + 2, f.end()); return ""; }
    if (op == "view.select") { v.selected = atoi(field(2).c_str()); return ""; }
    if (op == "view.reveal") { v.line = atoi(field(2).c_str()); v.rules["reveal"] = field(2) + " " + field(3); return ""; }
    if (op == "view.picture") { v.picture = field(2).empty() ? "" : field(2) + " " + field(3) + " " + field(4) + " " + field(5); return ""; }
    if (op == "view.icon") { if (field(7).find_first_not_of("-0123456789, ") != std::string::npos) return std::string("\x01") + "For input string: \"" + field(7) + "\""; v.picture = field(2) + " " + field(3) + " " + field(4) + " " + field(8); return ""; }
    if (op == "view.rowpictures")
    {
        v.picture.clear();
        for (size_t i = 2; i < f.size(); i++) {
            // the numbers and the mask are read as Java reads them: what is no number is refused there
            std::stringstream parts(f[i]); std::string one; int at = 0;
            while (std::getline(parts, one, '\t')) {
                bool number = !one.empty() && one.find_first_not_of(at == 5 ? "-0123456789, " : "-0123456789") == std::string::npos;
                if (at > 0 && !number && !(at == 5 && one.empty())) return std::string("\x01") + "For input string: \"" + one + "\"";
                at++;
            }
        }
        for (size_t i = 2; i < f.size(); i++) v.picture += (i > 2 ? "|" : "") + f[i].substr(0, f[i].find('\t'));
        return "";
    }
    if (op == "view.rowchecks")
    {
        if (v.kind != "table") return std::string("\x01") + "view " + field(1) + " is not a table";
        v.rules["checks"].clear();
        for (size_t i = 2; i < f.size(); i++) v.rules["checks"] += (i > 2 ? " " : "") + (f[i].empty() ? "-" : f[i]);
        return "";
    }
    if (op == "view.rowcolors")
    {
        v.rules["colors"].clear();
        for (size_t i = 2; i < f.size(); i++) v.rules["colors"] += (i > 2 ? ";" : "") + f[i];
        return "";
    }
    if (op == "view.picturename") return v.picture;
    if (op == "view.value") { v.value = atoi(field(2).c_str()); return ""; }
    if (op == "view.check") { v.checked = field(2) == "1" || field(2) == "2"; v.rules["check"] = field(2); return ""; }
    if (op == "view.intoview") { v.rules["intoview"] = std::to_string(atoi(v.rules["intoview"].c_str()) + 1); return ""; }
    if (op == "view.outline") { v.rules["outline"] = field(2); return ""; }
    if (op == "view.keys") { v.rules["keys"] = field(2); return ""; }
    if (op == "view.side") { v.rules["side"] = field(2); return ""; }
    if (op == "view.scale") { v.rules["scale"] = field(2); return ""; }
    if (op == "view.turn") { v.rules["turn"] = field(2); return ""; }
    if (op == "view.hint" || op == "view.image" || op == "canvas.save" || op == "view.gravity" || op == "view.compact" || op == "view.itemfont" || op == "view.order" || op == "view.lines") return "";
    if (op == "surface.stats") return std::to_string(v.drawn) + " 0 0";
    if (op == "surface.frame")
    {
        if (v.kind != "surface") return std::string("\x01") + "view " + field(1) + " is not a surface";
        for (size_t i = 3; i < f.size(); i++)
            if (!f[i].empty() && std::string("ZSPJVDC").find(f[i][0]) == std::string::npos)
                return std::string("\x01") + "surface.frame: a game surface has no command " + f[i].substr(0, 1);
        v.drawn++;
        return "";
    }
    if (op == "canvas.draw")
    {
        if (v.kind != "canvas") return std::string("\x01") + "view " + field(1) + " is not a canvas";
        // as the app's canvas: a command it does not have, or a colour Android cannot read, is an error
        for (size_t i = 2; i < f.size(); i++)
        {
            const std::string &c = f[i];
            if (c.empty()) continue;
            if (std::string("CWSXLPRFOETZNMDABGJKHVQY").find(c[0]) == std::string::npos)
                return std::string("\x01") + "canvas.draw: the canvas has no command " + c.substr(0, 1);
            if (c[0] == 'Y') v.rules["boxed"] = c;
            std::string colour;
            if (c[0] == 'C') colour = c.substr(c.length() > 2 ? 2 : c.length());
            if (c[0] == 'K' && c != "K -") colour = c.substr(c.length() > 2 ? 2 : c.length());
            if (c[0] == 'Q') colour = c.substr(c.rfind(' ') + 1);
            if (c[0] == 'C' || !colour.empty())
                if (colour.empty() || colour[0] != '#' || (colour.length() != 7 && colour.length() != 9)
                    || colour.find_first_not_of("0123456789abcdefABCDEF", 1) != std::string::npos)
                    return std::string("\x01") + "canvas.draw: Unknown color " + colour;
        }
        if (fakeAccess.count("pieces"))          // test.access pieces N: a picture has N outlines; view.get ID rule.pieces: how many came whole, how many in part
        {
            int outlines = 0, each = atoi(fakeAccess["pieces"].c_str());
            for (size_t i = 2; i < f.size(); i++) if (f[i].compare(0, 2, "R ") == 0) outlines++;
            int whole = 0, half = 0; sscanf(v.rules["pieces"].c_str(), "%d %d", &whole, &half);
            if (outlines > 0 && each > 0) { if (outlines % each == 0) whole++; else half++; }
            v.rules["pieces"] = std::to_string(whole) + " " + std::to_string(half);
        }
        v.drawn += (int)f.size() - 2;
        for (size_t i = 2; i < f.size(); i++) { v.text += f[i]; v.text += "|"; }   // (a test reads them back: view.get ID text)
        if (v.text.length() > 60000) v.text.erase(0, v.text.length() - 60000);
        return "";
    }
    if (op == "view.on") {          // an event Java does not have for this kind of view is refused, in Java's words (NativeViews.listen)
        const std::string &e = field(2); const std::string &k = v.kind;
        bool text = k == "edit" || k == "memo" || k == "label" || k == "button" || k == "check" || k == "radio";
        bool rows = k == "list" || k == "table";
        bool has = e == "click" || e == "repeat" || e == "focus" || e == "long" || e == "touch" || e == "key"
            || ((e == "header" || e == "check") && k == "table") || (e == "drag" && rows) || (e == "release" && k == "slider")
            || (e == "change" && (text || k == "slider")) || (e == "select" && (rows || k == "combo")) || (e == "enter" && text)
            || ((e == "pause" || e == "resume") && k == "surface");
        if (k == "surface" && e != "touch" && e != "pause" && e != "resume") has = false;
        if (!has) return std::string("\x01") + "view " + field(1) + " has no event called " + e;
    }
    if (op == "view.on") { if (field(2) == "click") v.wantsClick = true; if (field(2) == "change") v.wantsChange = true; if (field(2) == "select") v.wantsSelect = true; if (field(2) == "focus") v.wantsFocus = true; if (field(2) == "repeat") v.rules["repeat"] = "1"; return ""; }
    if (op == "view.focus") {
        if (fakeFocused != field(1)) {
            auto old = fakeViews.find(fakeFocused);
            if (old != fakeViews.end() && old->second.wantsFocus) fakeEvents.push_back(fakeFocused + "\x1f" + "focus" + "\x1f" + "0");
            fakeFocused = field(1);
            if (v.wantsFocus) fakeEvents.push_back(field(1) + "\x1f" + "focus" + "\x1f" + "1");
        }
        return "";
    }
    if (op == "view.click") { if (v.wantsClick) fakeEvents.push_back(field(1) + "\x1f" + "click" + "\x1f"); return ""; }
    if (op == "view.remove") { fakeViews.erase(field(1)); return ""; }
    return std::string("\x01") + "unknown operation " + op;
}

static bool fakeBatch(void *, const char *batch, size_t length, std::string &answers)
{
    std::lock_guard<std::mutex> guard(fakeLock);
    std::vector<std::string> records = split(std::string(batch, length), '\x1e');
    printf("BATCH|%zu operation(s), first %s\n", records.size(), split(records[0], '\x1f')[0].c_str());
    fflush(stdout);
    for (size_t i = 0; i < records.size(); i++)
    {
        std::vector<std::string> fields = split(records[i], '\x1f');
        for (auto &value : fields) for (auto &c : value) if (c == '\x1d') c = '\x1f';
        if (i > 0) answers += '\x1e';
        answers += fakeOperation(fields);
    }
    return true;
}

static bool fakeNext(void *, int ms, std::string &record)
{
    auto end = std::chrono::steady_clock::now() + std::chrono::milliseconds(ms);
    for (;;)
    {
        {
            std::lock_guard<std::mutex> guard(fakeLock);
            if (!fakeEvents.empty()) { record = fakeEvents.front(); fakeEvents.pop_front(); return true; }
        }
        if (std::chrono::steady_clock::now() >= end) return false;
        std::this_thread::sleep_for(std::chrono::milliseconds(2));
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

// A program runs on a thread of its own that ends with it, as in the app: what a
// library leaves behind for the end of a thread shows here too (dev67 and dev68
// had librxcryptonative.so unloaded before its thread's keys were cleaned up).
static int runOnThread(const char *program, const std::string &directory, const std::string &argument, OrxHostIO &io, std::string &result)
{
    int rc = -1;
    std::thread rexx([&] { rc = orxhost_run(program, directory.c_str(), argument.c_str(), io, result); });
    rexx.join();
    return rc;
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
    bool fake = getenv("ANDROIDFAKE") != NULL;
    OrxHostIO io = { out, in, cmd, webEval, webNext, fake ? fakeBatch : NULL, fake ? fakeNext : NULL, NULL };
    std::thread killer;
    if (halt) killer = std::thread([] { std::this_thread::sleep_for(std::chrono::milliseconds(700)); orxhost_halt(); });
    std::string result;
    int rc = runOnThread(argv[2], directory, argument, io, result);
    if (halt) killer.join();
    printf("RC|%d\nRESULT|%s\n", rc, result.c_str());
    if (twice)
    {
        // a second run in the same process: the app starts programs again
        std::string again;
        int rc2 = runOnThread(argv[2], directory, argument, io, again);
        printf("RC2|%d\n", rc2);
    }
    return 0;
}
