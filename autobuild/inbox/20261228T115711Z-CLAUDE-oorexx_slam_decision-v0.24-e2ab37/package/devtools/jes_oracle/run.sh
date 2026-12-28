# starts MVS 3.8j on a fresh copy of its disks; the process id goes to pid
cd /opt/mvsora/m38 && rm -f prt.txt prt00f.txt mvslog.txt herc.log cmd pid *.3350 && cp clean/*.3350 . && mkfifo cmd && chown mvs . cmd *.3350
cat > in.sh <<'E2'
export PATH=/opt/herc/bin:$PATH LD_LIBRARY_PATH=/opt/herc/lib:/opt/herc/lib/hercules
cd /opt/mvsora/m38; exec 7<>cmd; echo $$ > pid
exec hercules -d -f m38.cnf <&7 > herc.log 2>&1
E2
setsid su mvs -c "bash in.sh" >/dev/null 2>&1 &
