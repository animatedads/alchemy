#!/bin/bash
# usage: runtests.sh host|and   -- runs the ooRexx test suite, log in tests-<who>.log
who=$1; cd /home/claude/android/ootest-$who
if [ $who = host ]; then B=/home/claude/android/host; else B=/home/claude/android/x64; fi
export LD_LIBRARY_PATH=$B/lib:$B/bin PATH=$PWD:$PWD/framework:$B/bin:/system/bin:/usr/bin:/bin
export HOME=/home/claude/android/home-$who TMPDIR=/home/claude/android/tmp-$who; mkdir -p $HOME $TMPDIR
timeout 3000 rexx testOORexx.rex -s > /home/claude/android/tests-$who.log 2>&1
echo "rc=$?" > /home/claude/android/tests-$who.done
