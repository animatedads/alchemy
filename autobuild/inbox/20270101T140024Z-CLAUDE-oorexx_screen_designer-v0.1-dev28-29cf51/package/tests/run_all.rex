/* run_all.rex -- every suite, with a plugins folder made of the designer's index and these plugins.
   Architecture: Tom Dyer.  Code: Claude (Opus 5.6).  Needs ESTATE_PACKAGES and the REXX_PATH of integration.json. */
here = filespec("location", .context~package~name)
estate = value("ESTATE_PACKAGES", , "ENVIRONMENT")
if estate == "" then do; say "run_all: ESTATE_PACKAGES is not set"; exit 1; end
tmp = value("TMPDIR", , "ENVIRONMENT"); if tmp == "" then tmp = "/tmp"
dir = tmp"/screens-"random(1, 99999)
call SysMkDir dir; call SysMkDir dir"/screens"; call SysMkDir dir"/rpg"
do p over .array~of("screens", "rpg")
  call SysFileTree here"../plugins/"p"/*", "f.", "FO"
  do i = 1 to f.0; call SysFileCopy f.i, dir"/"p"/"filespec("name", f.i); end
end
out = .stream~new(dir"/index.txt"); out~open("write replace")
do name over .array~of(estate"/oorexx_oodialog_designer_v0.103/plugins/index.txt")      -- (it names the two plugins since v0.85)
  s = .stream~new(name); do l over s~arrayIn; out~lineOut(l); end; s~close; out~lineOut("")
end
out~close
bad = 0
address system "rexx" '"'here"t01_screens.rex"'"' dir; bad += (rc \= 0)
address system "rexx" '"'here"t02_random.rex"'"' "300 7" estate"/oorexx_terminal_machine_v0.22-candidate27/src"; bad += (rc \= 0)
address system "rexx" '"'here"t03_rpg.rex"'"' dir; bad += (rc \= 0)
address system "rexx" '"'here"t04_columns.rex"'"' '"'here"../plugins/rpg"'"' estate"/oorexx_asm_machine_v0.1-dev76/examples"; bad += (rc \= 0)
address system "rexx" '"'here"t05_workstation.rex"'"' dir estate"/oorexx_asm_machine_v0.1-dev76/src"; bad += (rc \= 0)
address system "rexx" '"'here"t06_subfiles.rex"'"' dir; bad += (rc \= 0)
address system "rexx" '"'here"t07_graphics.rex"'"' dir; bad += (rc \= 0)
address system "rexx" '"'here"random5292.rex"'"' "300 9 | python3" '"'here"witness/g5292.py"'"' 300; bad += (rc \= 0)
address system "rexx" '"'here"../examples/sales5292.rex"'"' dir"/sales.svg"; bad += (rc \= 0)
address system "rexx" '"'here"t08_gddm.rex"'"' dir; bad += (rc \= 0)
address system "rexx" '"'here"../examples/letters400.rex"'"' dir"/letters.svg"; bad += (rc \= 0)
address system "rexx" '"'here"../examples/gddm400.rex"'"' dir"/gddm.svg"; bad += (rc \= 0)
address system "rexx" '"'here"t10_lists_pictures.rex"'"' dir; bad += (rc \= 0)
address system "rexx" '"'here"t11_mvs.rex"'"' dir; bad += (rc \= 0)
address system "rexx" '"'here"t12_cobol.rex"'"' dir; bad += (rc \= 0)
address system "REXX_PATH='"dir"/rpg:"dir"/screens:"value("REXX_PATH", , "ENVIRONMENT")"' rexx" '"'here"t19_pli.rex"'"' dir; bad += (rc \= 0)
address system "REXX_PATH='"dir"/rpg:"dir"/screens:"value("REXX_PATH", , "ENVIRONMENT")"' rexx" '"'here"t20_exec.rex"'"' dir; bad += (rc \= 0)
address system "REXX_PATH='"dir"/rpg:"dir"/screens:"value("REXX_PATH", , "ENVIRONMENT")"' rexx" '"'here"t21_cobolstep.rex"'"' dir; bad += (rc \= 0)
address system "rexx" '"'here"t13_os4deck.rex"'"' estate; bad += (rc \= 0)
address system "rexx" '"'here"t09_alchemyos4.rex"'"' estate; bad += (rc \= 0)
address system "rexx" '"'here"t14_pub400.rex"'"' estate; bad += (rc \= 0)
address system "REXX_PATH='"dir"/rpg:"dir"/screens:"value("REXX_PATH", , "ENVIRONMENT")"' rexx" '"'here"t16_kicks.rex"'"'; bad += (rc \= 0)
ring = estate"/oorexx_ringside_v0.1-dev7/src"
if SysIsFileDirectory(ring) then do; address system "REXX_PATH='"ring":"here"../ringside:"dir"/rpg:"dir"/screens:"value("REXX_PATH", , "ENVIRONMENT")"' rexx" '"'here"t15_ringside.rex"'"' dir; bad += (rc \= 0); end
else say "t15: not run, there is no oorexx_ringside_v0.1-dev7"
address system "REXX_PATH='"dir"/rpg:"dir"/screens:"value("REXX_PATH", , "ENVIRONMENT")"' rexx" '"'here"t18_kicksrun.rex"'"' dir; bad += (rc \= 0)
home = value("AOS_HOME", , "ENVIRONMENT"); root = home"/.."; if SysIsFileDirectory(home"/../oorexx_logging_stream_target_v0.1") then root = home"/../.."; disks = value("AOS_VOLUMES", , "ENVIRONMENT"); kicks = value("KICKS_WORK", , "ENVIRONMENT")
if SysIsFileDirectory(ring) & home \== "" & disks \== "" & kicks \== "" then do; address system "AOS_PROGRAM='"here"t17_host.rex' ALCHEMY_REPO_ROOT='"root"' AOS_HOME='"home"' REXX_PATH='"ring":"here"../ringside:"here"../plugins/rpg:"here"../plugins/screens:"value("REXX_PATH", , "ENVIRONMENT")"' sh '"home"/aos.sh' t17 '"disks"' '"kicks"' '"here"..'"; bad += (rc \= 0); end
else say "t17: not run: it needs oorexx_ringside_v0.1-dev7, AOS_HOME, AOS_VOLUMES and KICKS_WORK"
call SysFileTree dir"/*", "f.", "FSO"
do i = 1 to f.0; call SysFileDelete f.i; end
call SysRmDir dir"/screens"; call SysRmDir dir"/rpg"; call SysRmDir dir
say "run_all:" word("PASS FAIL", 1 + (bad > 0))
exit bad
