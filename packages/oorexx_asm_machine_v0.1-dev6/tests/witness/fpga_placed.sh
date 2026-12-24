#!/bin/sh
# fpga_placed.sh FOLDER - the 8-bit probe design through nextpnr and icepack to a bitstream for a real iCE40 HX8K, back from the
# bitstream to Verilog with IceStorm, and then the same bus traffic on that.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
H=$(cd "$(dirname "$0")" && pwd); W=${1:-/tmp}
for t in yosys nextpnr-ice40 icepack iceunpack icebox_vlog iverilog; do command -v $t >/dev/null || { echo "skipped: $t is not here"; exit 0; }; done
yosys -q -p "read_verilog $H/../fpga/probe.v; chparam -set W 8 -set LOW 0 probe; synth_ice40 -top probe; rename -top probe; write_json $W/p.json" || exit 1
nextpnr-ice40 -q --hx8k --package ct256 --json $W/p.json --asc $W/p.asc --pcf-allow-unconstrained --seed 1 2>$W/pnr.log || { tail -3 $W/pnr.log; exit 1; }
icepack $W/p.asc $W/p.bin && iceunpack $W/p.bin $W/q.asc || exit 1
ls -l $W/p.bin | awk '{print "bitstream of",$5,"bytes"}'
nextpnr-ice40 -q --hx8k --package ct256 --json $W/p.json --pcf-allow-unconstrained --seed 1 --write $W/pl.json 2>/dev/null
python3 -I - $W/pl.json > $W/p.pcf <<'P' || exit 1
import json,sys
m=json.load(open(sys.argv[1]))["modules"]; m=m[[k for k in m if "SB_IO" not in k][0]]
import os
db=open(next(p for p in ("/usr/share/fpga-icestorm/chipdb/chipdb-8k.txt","/usr/share/icestorm/chipdb/chipdb-8k.txt","/usr/local/share/icebox/chipdb-8k.txt") if os.path.exists(p))).read()
pins={}
for l in db.split(".pins ct256")[1].split("\n.")[0].split("\n")[1:]:
    w=l.split()
    if len(w)>=4: pins["X%s/Y%s/io%s"%(w[1],w[2],w[3])]=w[0]
for n,c in m["cells"].items():
    if c["type"]=="SB_IO": print("set_io",n.replace("$sb_io",""),pins[c["attributes"]["NEXTPNR_BEL"]])
P
icebox_vlog -p $W/p.pcf $W/q.asc > $W/chip0.v || exit 1
yosys -q -p "read_verilog $W/chip0.v; proc; write_verilog -noattr $W/chip.v" || exit 1       # icebox declares its ports twice, which Icarus refuses
rexx "$H/fpga_bus.rex" $W $W/chip.v
