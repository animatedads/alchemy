#define _GNU_SOURCE
#include <errno.h>
#include <linux/reboot.h>
#include <net/if.h>
#include <signal.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/mount.h>
#include <sys/sysmacros.h>
#include <sys/reboot.h>
#include <sys/socket.h>
#include <sys/stat.h>
#include <sys/types.h>
#include <sys/wait.h>
#include <unistd.h>
#include <fcntl.h>
#include <stdlib.h>
#include <stdio.h>
static size_t slen(const char*s){size_t n=0;while(s&&s[n])n++;return n;} static void say(const char*s){if(write(2,s,slen(s))<0){}}
static int ensure_chr(const char *path, unsigned int major_n, unsigned int minor_n, mode_t perms) {
    struct stat st;
    if(lstat(path,&st)==0) {
        if(!S_ISCHR(st.st_mode) || st.st_rdev!=makedev(major_n,minor_n)) return -1;
        return 0;
    }
    if(errno!=ENOENT) return -1;
    return mknod(path,S_IFCHR|perms,makedev(major_n,minor_n));
}
static int devices(void){
    if(mkdir("/dev",0755)!=0 && errno!=EEXIST) return 1;
    if(ensure_chr("/dev/null",1,3,0666)!=0) return 2;
    if(ensure_chr("/dev/zero",1,5,0666)!=0) return 3;
    if(ensure_chr("/dev/console",5,1,0600)!=0) return 4;
    if(ensure_chr("/dev/random",1,8,0666)!=0) return 5;
    if(ensure_chr("/dev/urandom",1,9,0666)!=0) return 6;
    return 0;
}
static int net_l2(void){int fd=socket(AF_INET,SOCK_DGRAM,0);if(fd<0)return 1;struct ifreq ifr;memset(&ifr,0,sizeof ifr);strncpy(ifr.ifr_name,"eth0",IFNAMSIZ-1);if(ioctl(fd,SIOCGIFFLAGS,&ifr)!=0){close(fd);return 2;}ifr.ifr_flags|=IFF_UP|IFF_RUNNING;if(ioctl(fd,SIOCSIFFLAGS,&ifr)!=0){close(fd);return 3;}close(fd);return 0;}
static void read_line(const char*path,char*out,size_t cap){int fd=open(path,O_RDONLY);ssize_t n=fd<0?-1:read(fd,out,cap-1);if(fd>=0)close(fd);if(n<=0){out[0]=0;return;}while(n>0&&(out[n-1]=='\n'||out[n-1]=='\r'||out[n-1]==' '||out[n-1]=='\t'))n--;out[n]=0;}
static void base_env(void){clearenv();setenv("PATH","/usr/local/bin:/bin",1);setenv("HOME","/",1);setenv("TMPDIR","/tmp",1);setenv("LANG","C",1);setenv("LC_ALL","C",1);setenv("LD_LIBRARY_PATH","/usr/local/lib:/lib/x86_64-linux-gnu",1);setenv("REXX_PATH","/opt/rexxos/lib:/usr/local/bin:/boot",1);setenv("XTP_ROUTE_FILE","/etc/grid/xtp.routes.tsv",1);setenv("XTP_HEALTH_FILE","/var/grid/xtp-path-health.tsv",1);
 /* G6 (Claude (Opus 5.5), 9 Dec 2026): Queue Fabric over in-process XTP dev38 sessions.  The grid has no XTP service keys
    yet, so the session minimum is 'none'; every Queue Fabric frame stays sealed end to end (HMAC-SHA512, ChaCha20) under
    the commissioned pairwise keys, as it was over dev18. */
 setenv("QF_XTP_SERVICE","queue.transport",1);setenv("QF_XTP_SESSION_PROTECTION","none",1);}
int main(void){
 mkdir("/tmp",01777);chmod("/tmp",01777);mount("proc","/proc","proc",0,0);mount("sysfs","/sys","sysfs",0,0);say("RexxOS GRID MI: boot\n");
 int dev_rc=devices();if(dev_rc!=0){fprintf(stderr,"RexxOS GRID MI: devices FAIL code=%d errno=%d\n",dev_rc,errno);return 1;}if(net_l2()!=0){say("RexxOS GRID MI: XTP L2 interface FAIL\n");return 2;}base_env();
 char grid[64],node[64],mu[64],inc[96],mukey[129],route[16],mumac[32];read_line("/etc/grid/grid",grid,sizeof grid);read_line("/etc/grid/node",node,sizeof node);read_line("/etc/grid/mu",mu,sizeof mu);read_line("/etc/grid/incarnation",inc,sizeof inc);read_line("/etc/grid/mu-key",mukey,sizeof mukey);read_line("/etc/grid/route-id",route,sizeof route);read_line("/etc/grid/mu-mac",mumac,sizeof mumac);
 say("RexxOS GRID MI: XTP L2 READY interface=eth0 ip=none\n");
 pid_t l=fork();if(l==0){setenv("QF_XTP_MANAGER_NAME","GRID.MN.RUNTIME",1);char mgr[128];snprintf(mgr,sizeof mgr,"GRID.MN.%s",node);setenv("QF_XTP_MANAGER_NAME",mgr,1);setenv("QF_XTP_ROOT","/var/grid/qf-mi",1);setenv("QF_XTP_RECEIVER_RECEIPTS","1024",1);setenv("QF_XTP_RECEIPT_RENEW","512",1);setenv("QF_XTP_PEERS","/etc/grid/peers.manifest",1);char lp[128];snprintf(lp,sizeof lp,"GRID.MU.%s",mu);setenv("QF_XTP_LISTEN_PEERS",lp,1);char *const a[]={"/usr/local/bin/rexx","/boot/qf-xtp-session-server.rex",NULL};execv(a[0],a);_exit(127);}if(l<0)return 3;   /* G6: one rexx serves every request; it listens on eth0, the interface of the route to its MU */
 sleep(1);
 pid_t r=fork();if(r==0){char mupeer[128];snprintf(mupeer,sizeof mupeer,"GRID.MU.%s",mu);char *const a[]={"/usr/local/bin/rexx","/boot/grid-mn-agent.rex",grid,node,mu,inc,mupeer,"/etc/grid/xtp.routes.tsv",mukey,"queue.transport","/var/grid/register",route,"0","30",NULL};execv(a[0],a);_exit(127);}if(r<0){kill(l,SIGTERM);return 4;}
 sleep(2);
 pid_t p=fork();if(p==0){char *const a[]={"/usr/local/bin/rexx","/boot/grid-mesh-probe-all.rex",node,route,"/etc/grid/peers-connect","/etc/grid/xtp.routes.tsv","queue.transport","0","30",NULL};execv(a[0],a);_exit(127);}if(p<0){kill(r,SIGTERM);kill(l,SIGTERM);return 5;}
 /* G5.3 (Claude (Opus 5.5)): the job runner pulls jobs from the MU over Level 2. */
 pid_t j=fork();if(j==0){char mupeer[128];snprintf(mupeer,sizeof mupeer,"GRID.MU.%s",mu);char *const a[]={"/usr/local/bin/rexx","/boot/grid-mn-jobs.rex",grid,node,mu,mupeer,"/etc/grid/xtp.routes.tsv",mukey,"queue.transport",route,"10",NULL};execv(a[0],a);_exit(127);}if(j<0){kill(p,SIGTERM);kill(r,SIGTERM);kill(l,SIGTERM);return 6;}
 say("RexxOS GRID MI: Queue Fabric over in-process XTP dev38 sessions / Socket Provider dev14 agents STARTED\n");
 /* G5.3: as PID 1, init also reaps orphans (a job's leftover children); only an agent's exit is fatal. */
 int st=0;pid_t dead;do{dead=wait(&st);}while((dead<0&&errno==EINTR)||(dead>0&&dead!=l&&dead!=r&&dead!=p&&dead!=j));say("RexxOS GRID MI: agent terminated FAIL\n");kill(l,SIGTERM);kill(r,SIGTERM);kill(p,SIGTERM);kill(j,SIGTERM);waitpid(l,0,0);waitpid(r,0,0);waitpid(p,0,0);waitpid(j,0,0);sync();reboot(LINUX_REBOOT_CMD_RESTART);for(;;)pause();}
