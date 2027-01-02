"""in_terminal.py PANELDIR - drives the panel in a terminal, as a person does: reads the
screen, moves, types, chooses. Needs pyte. Architecture: Tom Dyer. Code: Claude (Opus
5.6), 23 Dec 2026. SHOW=1 prints the screen at each step."""
import fcntl, os, pty, select, struct, sys, termios, time, pyte
here = os.path.abspath(sys.argv[1]); address = sys.argv[2] if len(sys.argv) > 2 else "examples/form.html"
W, H = 200, 72
pid, fd = pty.fork()
if pid == 0:
    os.environ["TERM"] = "xterm-256color"; os.execvp("sh", ["sh", here + "/panel.sh", address])
fcntl.ioctl(fd, termios.TIOCSWINSZ, struct.pack("HHHH", H, W, 0, 0))
screen = pyte.Screen(W, H); stream = pyte.ByteStream(screen); bad = []
def pump(t):
    end = time.time() + t
    while time.time() < end:
        if select.select([fd], [], [], 0.05)[0]:
            try: stream.feed(os.read(fd, 65536))
            except OSError: return
def rows(): return list(screen.display)
def wait(text, t=60):
    end = time.time() + t
    while time.time() < end:
        pump(0.2)
        if any(text in r for r in rows()): return True
    return False
def check(name, ok):
    if os.environ.get("SHOW") or not ok: print("\n".join(r.rstrip() for r in rows() if r.strip()))
    if not ok: bad.append(name); print("FAIL", name)
def key(k): os.write(fd, k.encode()); pump(0.6)
def click(text, dx=1):
    for y, r in enumerate(rows()):
        x = r.find(text)
        if x >= 0:
            x += dx
            os.write(fd, f"\x1b[<0;{x+1};{y+1}M\x1b[<0;{x+1};{y+1}m".encode()); pump(1.0); return True
    return False
def row(text): return next((r for r in rows() if text in r), "")
if len(sys.argv) > 2:
    for t in sys.argv[3:]: check(t, wait(t, 120))
else:
    check("PN01 the page is there", wait("nothing chosen"))
    if bad: os.kill(pid, 9); sys.exit("FAIL panel: it did not start")
    pump(1)
    check("PN02 no link is offered before a line is chosen", "Gmail" not in row("[-") and "[-" in "".join(rows()))
    key("Zoe")
    check("PN03 a short page opens its one field; typing goes in, on the page", row("Name ").find("Zoe") == row("Name ").find("Name ") + 5)
    click("Gmail")
    check("PN04 a line with two links offers both, in order", "Gmail" in "".join(rows()) and any("Gmail" in r and "Images" in r and "[" in r for r in rows()[20:]))
    check("PN05 what was typed stays on the page", "Zoe" in row("Name "))
    key("\r")
    check("PN06 Enter there does not go to the first link", "Form test" in "".join(rows()) and "choose one below" in "".join(rows()))
    click("[Small")
    check("PN07 a drop-down stands in the page", "[v]" in row("Name "))
    click("[v]"); pump(0.5)
    check("PN08 it drops down", any("Large" in r for r in rows()))
    click("Large"); pump(1.5)
    check("PN09 the page knows the choice, and its script ran", "Large" in row("Name ") and "size changed" in "".join(rows()))
    click("Zoe"); key("\r"); wait("who=Zoe", 20)
    check("PN10 Enter in the field sends its form", "who=Zoe" in "".join(rows()) and "size=Large" in "".join(rows()))
key("\x1b"); done = 0
for _ in range(100):          # about a second is usual; a busy machine takes longer
    done, _ = os.waitpid(pid, os.WNOHANG)
    if done: break
    time.sleep(0.1)           # pump returns at once when the terminal is closed
if not done: os.kill(pid, 9); bad.append("Escape"); print("FAIL Escape did not end it")
print("FAIL panel: %d" % len(bad) if bad else "PASS panel")
sys.exit(1 if bad else 0)
