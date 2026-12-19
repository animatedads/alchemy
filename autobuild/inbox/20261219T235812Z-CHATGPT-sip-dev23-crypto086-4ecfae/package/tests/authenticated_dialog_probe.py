"""Two isolated ooRexx processes with real UDP and an ephemeral listening port."""
import os, pathlib, subprocess, selectors
here = pathlib.Path(__file__).resolve().parent
rexx = os.environ.get("REXX", "rexx")
prefix = [rexx]
if os.environ.get("SIP_CRYPTO_BACKEND","native") != "native":
    prefix += [str(here.parent/"examples/accelerated_start.rex")]
with subprocess.Popen(prefix + [str(here/"authenticated_dialog_server.rex")],
                      stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True) as server:
    try:
        sel = selectors.DefaultSelector()
        sel.register(server.stdout, selectors.EVENT_READ)
        assert sel.select(10), "SIP server did not start"
        ready = server.stdout.readline().strip()
        assert ready.startswith("READY "), ready
        print(ready)
        client = subprocess.run(prefix + [str(here/"authenticated_dialog_client.rex"),
                                 ready.split()[1]], capture_output=True, text=True, timeout=20)
        print(client.stdout, client.stderr, end="")
        assert client.returncode == 0, client.returncode
        out, _ = server.communicate(timeout=15)
        print(out, end="")
        assert server.returncode == 0, server.returncode
        assert "PASS authenticated dialog teardown" in out
    finally:
        if server.poll() is None:
            server.kill()
