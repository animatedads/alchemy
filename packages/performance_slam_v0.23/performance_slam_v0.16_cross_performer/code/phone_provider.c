/* Architecture: Tom Dyer | Coding: ChatGPT (GPT-6.2)
   Test-only provider: native PocketSphinx 0.8 ABI, acoustic phone loop.
   US English model is NOT a German phonetic recognizer. No translation.
   No emotional inference or facial motion decisions in this leaf.
   Source: https://github.com/cmusphinx/pocketsphinx (old PS ABI). */
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
typedef struct ps_decoder_s ps_decoder_t;
typedef struct ps_seg_s ps_seg_t;
typedef struct cmd_ln_s cmd_ln_t;
typedef struct arg_s arg_t;
extern const arg_t *ps_args(void);
extern cmd_ln_t *cmd_ln_init(cmd_ln_t *,const arg_t *,int,...);
extern int cmd_ln_free_r(cmd_ln_t *);
extern ps_decoder_t *ps_init(cmd_ln_t *);
extern int ps_free(ps_decoder_t *);
extern int ps_start_utt(ps_decoder_t *,const char *);
extern int ps_end_utt(ps_decoder_t *);
extern int ps_process_raw(ps_decoder_t *,const int16_t *,size_t,int,int);
extern ps_seg_t *ps_seg_iter(ps_decoder_t *,int32_t *);
extern ps_seg_t *ps_seg_next(ps_seg_t *);
extern const char *ps_seg_word(ps_seg_t *);
extern void ps_seg_frames(ps_seg_t *,int *,int *);
int main(int argc,char **argv){
 if(argc!=5){fprintf(stderr,"usage: %s PCM16LE HMM PHONE_LM OUTPUT.tsv\n",argv[0]);return 2;}
 FILE *in=fopen(argv[1],"rb");
 if(!in||fseek(in,0,SEEK_END))return 3;
 long bytes=ftell(in);
 if(bytes<2||bytes%2||bytes>16000*2L*300)return 3;
 rewind(in);int16_t *pcm=malloc(bytes);if(!pcm||fread(pcm,1,bytes,in)!=(size_t)bytes)return 3;fclose(in);
 cmd_ln_t *cfg=cmd_ln_init(NULL,ps_args(),1,"-hmm",argv[2],"-allphone",argv[3],"-allphone_ci","yes","-remove_silence","no","-beam","1e-20","-pbeam","1e-10","-lw","2.0","-samprate","16000","-frate","100","-logfn","/dev/null",NULL);
 if(!cfg){fprintf(stderr,"decoder configuration failed\n");return 4;}
 ps_decoder_t *ps=ps_init(cfg);if(!ps){fprintf(stderr,"decoder initialization failed\n");return 4;}
 if(ps_start_utt(ps,"test")<0||ps_process_raw(ps,pcm,bytes/2,0,1)<0||ps_end_utt(ps)<0){fprintf(stderr,"decoding failed\n");return 5;}
 FILE *out=fopen(argv[4],"w");if(!out)return 6;
 int32_t score=0;int n=0;
 for(ps_seg_t *seg=ps_seg_iter(ps,&score);seg;seg=ps_seg_next(seg)){
   int a,b;ps_seg_frames(seg,&a,&b);const char *s=ps_seg_word(seg);
   fprintf(out,"%d\t%d\t%s\n",a*10,(b+1)*10,s);n++;
 }
 printf("decoded %d phone intervals\n",n);
 fclose(out);ps_free(ps);cmd_ln_free_r(cfg);free(pcm);return n?0:7;
}
