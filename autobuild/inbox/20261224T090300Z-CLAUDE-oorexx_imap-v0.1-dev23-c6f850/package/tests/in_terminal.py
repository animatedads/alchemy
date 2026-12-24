# in_terminal.py SECONDS PROGRAM ARG... -- runs a full-screen program in an 80 by 24 terminal and prints what it wrote
import pty,os,sys,fcntl,termios,struct,select,time
pid,fd=pty.fork()
if pid==0:
    os.environ['TERM']='vt100'; time.sleep(.3); os.execvp(sys.argv[2],sys.argv[2:])
fcntl.ioctl(fd,termios.TIOCSWINSZ,struct.pack('HHHH',24,80,0,0)); end=time.time()+float(sys.argv[1])
while time.time()<end:
    if select.select([fd],[],[],.5)[0]:
        try: d=os.read(fd,4096)
        except OSError: break
        if not d: break
        sys.stdout.buffer.write(d); sys.stdout.flush()
else: os.kill(pid,9)
