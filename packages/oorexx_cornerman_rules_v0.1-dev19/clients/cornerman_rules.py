"""cornerman_rules.py -- ask a decision endpoint. One file, no other packages.
Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-23.

    from cornerman_rules import decide
    if decide("checkPermitted", age=44, place="Wales")["permitted"] == "yes": ...

The key comes from the environment: CORNERMAN_KEY. CORNERMAN_STAGE is dev, live
or prod (prod when absent). CORNERMAN_TIMEOUT is in seconds (90 when absent: an
endpoint may ask an LLM). There is no default answer: without a decision,
decide raises NoDecision, and its status and needs say why.
"""
import json
import os
import urllib.error
import urllib.request

SITE = "https://cornerman.rasenfalcon.com"


class NoDecision(Exception):
    """receipt: for a call about a person that decided nothing. Keep it."""
    def __init__(self, why, status="NO_ANSWER", needs=(), receipt=None):
        super().__init__(why)
        self.status, self.needs, self.receipt = status, list(needs), receipt


class Decision(dict):
    """The results by name; answer is everything that came back, with because,
    release, rulesChangeOn, and, for a decision about a person, receipt and notice."""
    answer = {}


class _Stay(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, *a, **k):  # the key goes to one address only
        return None


def decide(endpoint, parameters=None, *, answers=None, **more):
    site = os.environ.get("CORNERMAN_URL", SITE).rstrip("/")
    if not site.startswith(("https://", "http://127.0.0.1:", "http://localhost:")):
        raise NoDecision("the address must begin with https://")
    body = {"parameters": {**(parameters or {}), **more}, "stage": os.environ.get("CORNERMAN_STAGE", "prod")}
    if answers:
        body["answers"] = answers
    key = os.environ.get("CORNERMAN_KEY", "").strip()
    if not all(32 < ord(c) < 127 for c in key):   # an error of http.client would print the key
        raise NoDecision("CORNERMAN_KEY holds a character that no key has")
    call = urllib.request.Request(site + "/api/decide/" + urllib.request.quote(endpoint, safe=""), json.dumps(body).encode(),
                                  {"content-type": "application/json", "authorization": "Bearer " + key})
    try:
        with urllib.request.build_opener(_Stay).open(call, timeout=float(os.environ.get("CORNERMAN_TIMEOUT", "90"))) as r:
            text, code = r.read(), r.status
    except urllib.error.HTTPError as e:
        text, code = e.read(), e.code
    except OSError as e:
        raise NoDecision("no answer: %s" % e) from None
    try:
        got = json.loads(text)
        status = got.get("status") or got.get("error") or got["code"]   # code: a refusal of Cornerman itself
    except (ValueError, KeyError, AttributeError, TypeError):
        raise NoDecision("the answer cannot be read (HTTP %s)" % code) from None
    if status != "DECIDED":
        needs = [x["parameter"] for x in got.get("missing", [])] + [x["field"] for x in got.get("invalid", [])] + [x["question"] for x in got.get("open", [])]
        why = got.get("why") or got.get("detail") or ", ".join(needs)
        if code == 401:
            why += ". Make a key on the page /programs and put it into CORNERMAN_KEY"
        raise NoDecision("%s: %s: %s" % (endpoint, status, why), status, needs, got.get("receipt"))
    d = Decision(got["result"])
    d.answer = got
    return d
