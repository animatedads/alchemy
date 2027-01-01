#!/usr/bin/env python3
"""
Generated from Plan42 module: PreferredCapabilitiesSmoke
Smoke test for preferred.log, preferred.cli, preferred.json and preferred.api registry/audit wiring.

This file was emitted by plan42c.py.  Do not hand-edit generated output
unless you are deliberately breaking the Ouroboros loop.
"""

# PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN
# H4sIAAAAAAAC/51Uy27bMBD8FYJnRa2DnnzNobciQI+BEWzElcqWIlk+EguG/r1L6mEqdmogJ5Fc
# 7s7OzFInLtA3TtogjeZ7/rM3f5AF9IG1xjHrsEXnUNTKdFWxbZQst7+90Qy0KI7ASuawkz644QtE
# IQN7k07qruYV742ICgnvcbn/ABZepJJBos9N0C1tqDm+fzrxFyOGvADX+WJx4hp6PH+nT8WNpfUr
# OFqGwaYAtcHHcY4QtR5CCmJvFYTpArhA7Z0pMJ/FSDqcUt2Rj4dqAdooU0vdmgVWUsnn6JGP1dqW
# hUEZEMsVgY0Ch+fuhGxSO6+gYmaDOjiJmWBjog4Fw2l/jaKkc2KoQJfSzPtrCYrMeSJhDintU0Lm
# vseCKOqGTPuYaMoueK52XtdpAzxhXXMgTV9Nlck92Q6XPqT+8GhdQe9dn5cM54CJwcYNbA9SL2mO
# wlInehYc9M+pQGlatmR1pNB7rTZj5fSkxKL74vKUekj4K9+MsHloNQiwATNBh3+jpHO+b0F5JLHR
# +elx7+qvGax8xTVB+8WL2NPgbadOYAtR0XJX8VZBR2Xu7pbufqFKMnx3iPnpLOcfDORai9uhcng8
# 8qLmMqZzzQfT98A8JmUCvcUUjtAhSyLeGOEzziOlfbsvYWZ9Z5QftGPBsC4xuJzxs5bBxf9L+W4G
# N0bcTF5/IbfTKM9bbPJ2x8d/VRbsZMAFAAA=
# PLAN42_EMBEDDED_SPEC_GZIP_BASE64_END

from pathlib import Path
from typing import Any
import json
import re
import sys

def _p42_unresolved_impl(name, *args):
    raise NotImplementedError(f"Plan42 implementation is unresolved: {name} args={args!r}")


def _p42_file_path(path):
    import os
    root = os.environ.get("PLAN42_FILE_ROOT", "")
    if not root:
        raise RuntimeError("no file folder: set PLAN42_FILE_ROOT")
    text = str(path)
    if os.path.isabs(text) or ".." in text.split("/"):
        raise ValueError("path leaves the folder: " + text)
    base = os.path.realpath(root)
    full = os.path.realpath(os.path.join(base, text))
    if full != base and not full.startswith(base.rstrip("/") + "/"):
        raise ValueError("path leaves the folder: " + text)
    return full


class _p42_preferred_file_stream_lines:
    # each loop over it reads the file again from the start, on every target
    def __init__(self, input_path):
        self.input_path = input_path

    def __iter__(self):
        return _p42_file_lines(self.input_path)


def _p42_file_to_read(path):
    import os
    full = _p42_file_path(path)
    if not os.path.exists(full):
        raise FileNotFoundError("file not found: " + str(path))
    if not os.path.isfile(full):
        raise PermissionError("file not readable: " + str(path))
    return full


def _p42_preferred_file_read_text(input_path):
    full = _p42_file_to_read(input_path)
    try:
        with open(full, "rb") as source:
            data = source.read()
    except OSError:
        raise PermissionError("file not readable: " + str(input_path)) from None
    try:
        return data.decode("utf-8")
    except UnicodeDecodeError:
        raise ValueError("not UTF-8: " + str(input_path)) from None


def _p42_preferred_file_exists(path):
    import os
    return os.path.exists(_p42_file_path(path))


def _p42_preferred_file_write_text(path, text, replace=False):
    import os
    if not isinstance(text, str):
        raise TypeError("write_text needs text")
    if not isinstance(replace, int) or replace not in (0, 1):
        raise TypeError("write_text: replace is true or false")
    full = _p42_file_path(path)
    if os.path.isdir(full):
        raise PermissionError("file not writable: " + str(path))
    if not os.path.isdir(os.path.dirname(full)):
        raise FileNotFoundError("folder not found: " + str(path))
    data = text.encode("utf-8")
    try:
        with open(full, "wb" if replace else "xb") as target:
            target.write(data)
    except FileExistsError:
        raise FileExistsError("file exists: " + str(path)) from None
    except OSError:
        raise PermissionError("file not writable: " + str(path)) from None


def _p42_preferred_file_read_lines(input_path):
    return list(_p42_file_lines(input_path))


def _p42_file_lines(input_path):
    full = _p42_file_to_read(input_path)
    try:
        source = open(full, "r", encoding="utf-8", newline="\n")
    except OSError:
        raise PermissionError("file not readable: " + str(input_path)) from None
    with source:
        try:
            for line in source:
                if line.endswith("\n"):
                    line = line[:-2] if line.endswith("\r\n") else line[:-1]
                yield line
        except UnicodeDecodeError:
            raise ValueError("not UTF-8: " + str(input_path)) from None


def _p42_preferred_data_jsonl_parse(raw_line):
    raw = raw_line.strip()
    if not raw:
        return None
    try:
        return json.loads(raw)
    except Exception:
        return None


def _p42_preferred_ui_progress(line_n, progress_interval, message=""):
    try:
        interval = int(progress_interval)
    except Exception:
        interval = 0
    if interval > 0 and int(line_n) % interval == 0:
        print(f"[plan42] {line_n}: {message}", file=sys.stderr)


def _p42_preferred_file_multiwrite_open(output_dir, target_langs, kinds):
    root = Path(output_dir)
    root.mkdir(parents=True, exist_ok=True)
    handles = {}
    for lang in target_langs:
        for kind in kinds:
            path = root / f"{lang}.{kind}"
            handles[(lang, kind)] = path.open("w", encoding="utf-8")
    return handles


def _p42_preferred_file_multiwrite_write(handles, lang, kind, text):
    handle = handles.get((lang, kind))
    if handle is None:
        raise KeyError(f"no Plan42 multiwrite handle for {(lang, kind)!r}")
    handle.write(str(text))


def _p42_preferred_file_multiwrite_close(handles):
    for handle in handles.values():
        handle.close()


def _p42_tsv_cell(value):
    if value is None:
        raise TypeError("write_tsv: a cell is nil")
    if isinstance(value, (list, tuple, set, dict)):
        raise TypeError("write_tsv: a cell is not a single value")
    text = str(value)
    if "\t" in text or "\n" in text or "\r" in text:
        raise ValueError("write_tsv: a cell has a tab or a line end")
    return text


def _p42_preferred_file_write_tsv(path, rows, replace=False):
    if rows is None or isinstance(rows, (str, bytes, int, float)):
        raise TypeError("write_tsv needs a list or a dict of rows")
    lines = []
    if isinstance(rows, dict):
        for key in sorted(rows):
            value = rows[key]
            if isinstance(value, (list, tuple, set)):
                value = " ".join(_p42_tsv_cell(x) for x in value)
            lines.append(_p42_tsv_cell(key) + "\t" + _p42_tsv_cell(value) + "\n")
    else:
        for row in rows:
            if isinstance(row, (list, tuple)):
                lines.append("\t".join(_p42_tsv_cell(x) for x in row) + "\n")
            else:
                lines.append(_p42_tsv_cell(row) + "\n")
    _p42_preferred_file_write_text(path, "".join(lines), replace)


def _p42_soundex_key(text):
    s = re.sub(r"[^A-Za-z]", "", str(text).upper())
    if not s:
        s = re.sub(r"\s+", "", str(text).upper())[:1] or "_"
    first = s[0]
    table = str.maketrans({
        "B":"1","F":"1","P":"1","V":"1",
        "C":"2","G":"2","J":"2","K":"2","Q":"2","S":"2","X":"2","Z":"2",
        "D":"3","T":"3","L":"4","M":"5","N":"5","R":"6",
    })
    digits = s.translate(table)
    compact = []
    last = ""
    for ch in digits[1:]:
        if ch.isdigit() and ch != last:
            compact.append(ch)
        last = ch
    return (first + "".join(compact) + "000")[:4]


def _p42_preferred_data_soundex_from_ipa(output_dir, lang):
    path = Path(output_dir) / f"{lang}.ipa"
    buckets = {}
    if not path.exists():
        return buckets
    with path.open("r", encoding="utf-8", errors="replace") as f:
        for line in f:
            line = line.rstrip("\n")
            if not line or "\t" not in line:
                continue
            word, ipa = line.split("\t", 1)
            key = _p42_soundex_key(ipa or word)
            buckets.setdefault(key, []).append(word)
    return buckets


_P42_TOPIC_NOISE = {
    "noun", "verb", "adjective", "adverb", "proper", "pronoun", "article",
    "preposition", "conjunction", "interjection", "particle", "determiner",
    "plural", "singular", "masculine", "feminine", "neuter", "common",
    "uncountable", "countable", "transitive", "intransitive", "obsolete",
}


def _normalise_topic(raw):
    text = str(raw or "").strip().lower()
    text = re.sub(r"^[a-z]{2,5}[:_/ -]+", "", text)
    text = re.sub(r"[^\w\s-]+", " ", text, flags=re.UNICODE)
    words = [w for w in re.split(r"\s+", text) if w and w not in _P42_TOPIC_NOISE]
    if not words:
        return ""
    topic = " ".join(words).strip()
    return topic if len(topic) >= 3 else ""


def _extract_topics(entry):
    found = set()
    def add(value):
        if isinstance(value, str):
            n = _normalise_topic(value)
            if n:
                found.add(n)
        elif isinstance(value, list):
            for item in value:
                add(item)
    for key in ("topics", "categories", "tags", "raw_tags"):
        add(entry.get(key))
    for sense in entry.get("senses", []) or []:
        if not isinstance(sense, dict):
            continue
        for key in ("topics", "categories", "tags", "raw_tags"):
            add(sense.get(key))
        for gloss in sense.get("glosses", []) or []:
            if isinstance(gloss, str) and len(gloss) <= 80:
                add(gloss)
    return sorted(found)


def _first_ipa(entry):
    for sound in entry.get("sounds", []) or []:
        if not isinstance(sound, dict):
            continue
        ipa = sound.get("ipa") or sound.get("enpr") or ""
        if ipa:
            return str(ipa).strip("/[] ")
    return ""


def _p42_collapse_tsv(path, merge=False):
    p = Path(path)
    if not p.exists():
        return
    rows = {}
    order = []
    with p.open("r", encoding="utf-8", errors="replace") as f:
        for line in f:
            line = line.rstrip("\n")
            if not line:
                continue
            if "\t" in line:
                key, value = line.split("\t", 1)
            else:
                key, value = line, ""
            if key not in rows:
                rows[key] = set() if merge else value
                order.append(key)
            if merge:
                rows[key].update(x for x in value.split() if x)
    with p.open("w", encoding="utf-8") as f:
        for key in order:
            value = " ".join(sorted(rows[key])) if merge else rows[key]
            f.write(f"{key}\t{value}\n")


def _p42_wik_collapse_words(output_dir, lang):
    _p42_collapse_tsv(Path(output_dir) / f"{lang}.words", merge=False)


def _p42_wik_collapse_scope(output_dir, lang):
    _p42_collapse_tsv(Path(output_dir) / f"{lang}.scope", merge=True)


def _p42_wik_collapse_ipa(output_dir, lang):
    _p42_collapse_tsv(Path(output_dir) / f"{lang}.ipa", merge=False)

def _p42_split_cli_list(value):
    if value is None or value == "":
        return []
    if isinstance(value, (list, tuple)):
        return [str(x) for x in value]
    return [x.strip() for x in str(value).split(",") if x.strip()]


def _p42_preferred_log_debug(message, context=None):
    import logging as _logging
    _logging.getLogger("plan42").debug(str(message), extra={"plan42_context": context or {}})


def _p42_preferred_log_info(message, context=None):
    import logging as _logging
    _logging.getLogger("plan42").info(str(message), extra={"plan42_context": context or {}})


def _p42_preferred_log_warn(message, context=None):
    import logging as _logging
    _logging.getLogger("plan42").warning(str(message), extra={"plan42_context": context or {}})


def _p42_preferred_log_error(message, context=None):
    import logging as _logging
    _logging.getLogger("plan42").error(str(message), extra={"plan42_context": context or {}})


def _p42_preferred_log_fatal(message, context=None):
    import logging as _logging
    _logging.getLogger("plan42").critical(str(message), extra={"plan42_context": context or {}})
    raise SystemExit(1)


def _p42_preferred_log_structured(level, event, fields=None):
    import logging as _logging
    payload = {"event": str(event), "fields": fields or {}}
    _logging.getLogger("plan42").log(getattr(_logging, str(level).upper(), _logging.INFO), json.dumps(payload, sort_keys=True))


def _p42_preferred_json_parse(text):
    return json.loads(text)


def _p42_preferred_json_stringify(value):
    return json.dumps(value, ensure_ascii=False, sort_keys=True)


def _p42_preferred_json_read(path):
    with Path(path).open("r", encoding="utf-8") as _f:
        return json.load(_f)


def _p42_preferred_json_write(value, path):
    p = Path(path)
    p.parent.mkdir(parents=True, exist_ok=True)
    with p.open("w", encoding="utf-8") as _f:
        json.dump(value, _f, ensure_ascii=False, sort_keys=True, indent=2)
        _f.write("\n")


def _p42_preferred_json_write_atomic(value, path):
    p = Path(path)
    p.parent.mkdir(parents=True, exist_ok=True)
    tmp = p.with_name(p.name + ".tmp")
    _p42_preferred_json_write(value, tmp)
    tmp.replace(p)


def _p42_preferred_api_adapter(config):
    if not isinstance(config, dict):
        raise TypeError("preferred.api.adapter expects a dict")
    out = dict(config)
    out.setdefault("timeout", 30)
    out.setdefault("headers", {})
    out.setdefault("audit", True)
    return out


def _p42_preferred_api_auth_bearer(token):
    if not token:
        raise ValueError("empty bearer token refused")
    return {"Authorization": "Bearer " + str(token)}


def _p42_preferred_api_validate_request(schema, payload):
    # Minimal structural validator.  Full schema engines belong behind backend
    # libraries; this catches required keys without inventing a schema dialect.
    if not isinstance(schema, dict):
        return True
    required = schema.get("required", [])
    missing = [k for k in required if not isinstance(payload, dict) or k not in payload]
    if missing:
        raise ValueError("API request missing required keys: " + ", ".join(map(str, missing)))
    return True


def _p42_preferred_api_validate_response(schema, payload):
    return _p42_preferred_api_validate_request(schema, payload)


def _p42_preferred_api_map_error(status, body=None):
    return {"status": int(status), "body": body, "retryable": int(status) in {408, 409, 425, 429, 500, 502, 503, 504}}


def _p42_preferred_api_audit_call(name, details=None):
    _p42_preferred_log_structured("info", "api.call", {"name": name, "details": details or {}})


def _p42_preferred_api_request(adapter, endpoint, params=None):
    import urllib.parse as _urlparse
    import urllib.request as _urlrequest
    cfg = _p42_preferred_api_adapter(adapter)
    base = str(cfg.get("base_url", "")).rstrip("/")
    if not base:
        raise ValueError("preferred.api.request requires base_url")
    endpoint_text = str(endpoint).lstrip("/")
    url = base + "/" + endpoint_text
    method = str(cfg.get("method", "GET")).upper()
    headers = dict(cfg.get("headers", {}))
    timeout = int(cfg.get("timeout", 30))
    data = None
    if method == "GET" and params:
        url += ("&" if "?" in url else "?") + _urlparse.urlencode(params)
    elif params is not None:
        data = json.dumps(params).encode("utf-8")
        headers.setdefault("Content-Type", "application/json")
    req = _urlrequest.Request(url, data=data, headers=headers, method=method)
    if cfg.get("audit", True):
        _p42_preferred_api_audit_call(endpoint_text, {"method": method})
    with _urlrequest.urlopen(req, timeout=timeout) as resp:
        raw = resp.read()
        text = raw.decode("utf-8", errors="replace")
        ctype = resp.headers.get("Content-Type", "")
        if "json" in ctype.lower():
            try:
                return json.loads(text)
            except Exception:
                return text
        return text


def _p42_preferred_api_get(adapter, endpoint, params=None):
    cfg = dict(adapter)
    cfg["method"] = "GET"
    return _p42_preferred_api_request(cfg, endpoint, params)


def _p42_preferred_api_post(adapter, endpoint, payload=None):
    cfg = dict(adapter)
    cfg["method"] = "POST"
    return _p42_preferred_api_request(cfg, endpoint, payload)

def main(name: str, count: int, langs: Any):
    _p42_preferred_log_info('starting preferred smoke for {name}'.format(name=name))
    payload: dict = {'name': name, 'count': count, 'langs': langs}
    encoded: str = _p42_preferred_json_stringify(payload)
    print(encoded)


if __name__ == "__main__":
    import argparse as _p42_argparse
    _p42_parser = _p42_argparse.ArgumentParser()
    _p42_parser.add_argument('--name', dest='name', help='Name to greet', required=False, default='Plan42')
    _p42_parser.add_argument('--count', dest='count', help='Greeting count', type=int, required=False, default=1)
    _p42_parser.add_argument('--langs', dest='langs', default='py,rexx', help='Comma separated language list (comma-separated)')
    _p42_args = _p42_parser.parse_args()
    _p42_name = _p42_args.name
    _p42_count = _p42_args.count
    _p42_langs = _p42_split_cli_list(_p42_args.langs)
    main(_p42_name, _p42_count, _p42_langs)
