# make.py -- run in an empty folder, with ALCHEMY_REPO_ROOT set. Then for each of sheet, grounds, vat: sh NAME/core.sh WORKDIR
# (ALCHEMY_REPO_ROOT, REXXSQL_LIB). Not run by the package test: it needs the core, sqlite and a listener. It makes copies of three plugins' tests/unit_api.rex that stop after the set-up and time one request at three depths. Claude (Sonnet 5.6), 2026-12-31.
import os, pathlib, shutil
P = pathlib.Path(os.environ['ALCHEMY_REPO_ROOT']) / 'packages'
cases = {
 'sheet': ('oorexx_cornerman_sheet_v0.1-dev2', "call report 'SC03'", "'sheet.read'", "ex['read']", "'/api/sheet/read'",
           ["x = call2('POST', '/api/sheetwork/policy_put', K1, ex['policy_put']); x = call2('POST', '/api/sheetwork/keep', K1, ex['keep']); x = call2('POST', '/api/sheetwork/set', K1, ex['set'])", "st_ = .MemoryStore~new; t_ = '2026-12-23T21:00:00Z'; x = .SheetDoor~ask(st_, t_, 'policy_put', ex['policy_put']); x = .SheetDoor~ask(st_, t_, 'keep', ex['keep']); x = .SheetDoor~ask(st_, t_, 'set', ex['set'])"],
           ".SheetDoor~ask(st_, t_, 'read', ex['read'])"),
 'grounds': ('oorexx_cornerman_grounds_v0.1-dev10', "call report 'GC03'", "'grounds.weigh'", "ex['weigh']", "'/api/grounds/weigh'", [], ".GroundsDoor~ask('2026-12-23T21:00:00Z', 'weigh', ex['weigh'])"),
 'vat': ('oorexx_cornerman_vat_v0.1-dev11', "call report 'AP02'", "'vat.sale'", "SALE", "'/api/vat/sale'", [], ".VatDoor~ask('2026-12-23T21:00:00Z', 'sale', SALE)"),
}
for name, (folder, after, tool, body, path, setup, direct) in cases.items():
    d = pathlib.Path(name)
    shutil.rmtree(d, ignore_errors=True); shutil.copytree(P / folder, d)
    f = d / 'tests/unit_api.rex'; lines = f.read_text().split('\n')
    i = [n for n, l in enumerate(lines) if l.startswith(after)]; assert len(i) == 1, (name, i)
    block = setup + [
      "N_ = 50; numeric digits 20",
      "s_ = 0; do k_ = 1 to N_ + 3; t0_ = .DateTime~new; o_ = " + direct + "; d_ = (.DateTime~new - t0_)~totalSeconds; if o_['status'] \\= 200 then do; say 'BAD door' o_['body']~left(200); leave; end; if k_ > 3 then s_ = s_ + d_; end",
      "say 'CORE " + name + " door' format(s_ * 1000 / N_, , 2) 'bytes' o_['body']~length",
      "s_ = 0; do k_ = 1 to N_ + 3; t0_ = .DateTime~new; o_ = tool(" + tool + ", " + body + "); d_ = (.DateTime~new - t0_)~totalSeconds; if isError(o_) then do; say 'BAD tool' flatv(o_)~left(200); leave; end; if k_ > 3 then s_ = s_ + d_; end",
      "say 'CORE " + name + " mcp' format(s_ * 1000 / N_, , 2)",
      's_ = 0; a_ = 0; do k_ = 1 to N_ + 3; f_ = work\'tb\'k_; call putText f_\'.f\', @BODY@; url_ = site || @PATH@; cmd_ = \'curl --noproxy "*" -s -m 20 --cacert "\' || work || \'tls.crt" --connect-to cornerman.rasenfalcon.com:443:127.0.0.1:\' || li~port || \' -o "\' || f_ || \'.b" -D "\' || f_ || \'.h" -X POST -H "Authorization: Bearer \' || K1 || \'" -H "Content-Type: application/json" --data-binary "@\' || f_ || \'.f"\'; cmd_ = cmd_ "-w \'%{http_code} %{time_total} %{time_appconnect}\'" \'"\' || url_ || \'" > "\' || f_ || \'.w"\'; x = run1(cmd_, f_); parse value fileBytes(f_\'.w\') with code_ total_ app_ .; if code_ \\= 200 then do; say \'BAD tls\' code_ fileBytes(f_\'.b\')~left(200); leave; end; if k_ > 3 then do; s_ = s_ + total_; a_ = a_ + app_; end; end'.replace("@BODY@", body).replace("@PATH@", path),
      "say 'CORE " + name + " tls' format(s_ * 1000 / N_, , 2) 'handshake' format(a_ * 1000 / N_, , 2)",
      "say 'CORE " + name + " guard' reg~guardRefusals",
      "x = li~stop; exit 0"]
    lines[i[0] + 1:i[0] + 1] = block
    if name == 'sheet': lines.append('::requires "' + str((d / 'tests/MemoryStore.cls').resolve()) + '"')
    f.write_text('\n'.join(lines))
    (d / 'core.sh').write_text('#!/bin/sh\nset -eu\nrules=$(cd "$(dirname "$0")" && pwd); W="$1"; mkdir -p "$W/ap"\n. "$rules/tests/core_env.sh"\ncd "$CM"\ntimeout -k 5 500 rexx tests/with_crypto.rex "$rules/tests/unit_api.rex" "$W/ap" "$HOLD" "$BRIDGE" "$rules" "$CM"\n')
