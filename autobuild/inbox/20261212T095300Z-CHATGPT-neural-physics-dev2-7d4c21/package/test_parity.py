"""Synthetic-weight CPU oracle; not a pretrained-model or physics qualification."""
import ctypes as c
from pathlib import Path
import numpy as np
import torch
from torch import nn
from torch.nn import functional as F

torch.set_num_threads(1)
class GraphBlock(nn.Module):
    def __init__(self):
        super().__init__(); self.norm1=nn.LayerNorm(96); self.projection=nn.Linear(96,96); self.norm2=nn.LayerNorm(96); self.mlp=nn.Sequential(nn.Linear(96,384),nn.GELU(),nn.Linear(384,96))
    def forward(self,x,row,nbr):
        x=x+self.projection(F.embedding_bag(nbr,self.norm1(x),row,mode='mean',include_last_offset=True))
        return x+self.mlp(self.norm2(x))
class Oracle(nn.Module):
    def __init__(self):
        super().__init__(); self.input_encoder=nn.Sequential(nn.Linear(9,96),nn.SiLU(),nn.Linear(96,96)); self.blocks=nn.ModuleList([GraphBlock()]); self.output_norm=nn.LayerNorm(96); self.direction_head=nn.Sequential(nn.Linear(96,96),nn.SiLU(),nn.Linear(96,3)); self.scale_head=nn.Sequential(nn.Linear(96,96),nn.SiLU(),nn.Linear(96,3))
    def forward(self,x,row,nbr,log):
        h=self.output_norm(self.blocks[0](self.input_encoder(x),row,nbr)); return self.direction_head(h).tanh(), (log+2*(self.scale_head(h.mean(0))/2).tanh()-1).clamp_min(-20)
fp=np.ctypeslib.ndpointer(dtype=np.float32,flags='C_CONTIGUOUS'); ip=np.ctypeslib.ndpointer(dtype=np.int32,flags='C_CONTIGUOUS')
f=c.CDLL(str(Path(__file__).with_name('libnedo_cpu.so'))).nedo_forward_v1
f.argtypes=[c.c_int,c.c_int,ip,ip,fp,fp,c.c_int,fp,fp,fp]; f.restype=c.c_int
checks=0; maxerr=0
for seed in range(5):
    torch.manual_seed(seed); model=Oracle().eval(); weights=torch.cat([p.detach().flatten() for p in model.parameters()]).numpy(); assert weights.size==113574,weights.size
    for n in [1,2,9,64,257]:
        for kind in ['empty','chain','random']:
            rng=np.random.default_rng(seed+n); adj=[([] if kind=='empty' else ([i-1] if i else [])+([i+1] if i+1<n else []) if kind=='chain' else rng.integers(0,n,size=int(rng.integers(0,9))).tolist()) for i in range(n)]
            row=np.array([0]+list(np.cumsum([len(a) for a in adj])),dtype=np.int32); nbr=np.array([j for a in adj for j in a],dtype=np.int32)
            x=(rng.normal(size=(n,9))*3).astype(np.float32); log=np.array([-20,-9,0],np.float32)
            with torch.no_grad(): d,s=model(torch.from_numpy(x),torch.from_numpy(row).long(),torch.from_numpy(nbr).long(),torch.from_numpy(log))
            out=np.full((n,3),np.nan,np.float32); scale=np.full(3,np.nan,np.float32)
            assert f(n,len(nbr),row,nbr,x,weights,len(weights),log,out,scale)==0
            np.testing.assert_allclose(out,d.numpy(),atol=3e-6,rtol=3e-5); np.testing.assert_allclose(scale,s.numpy(),atol=3e-6,rtol=3e-5)
            maxerr=max(maxerr,float(np.max(np.abs(out-d.numpy()))),float(np.max(np.abs(scale-s.numpy())))); checks+=1
for reason in ['count','row','neighbor','nan']:
    x=np.zeros((2,9),np.float32); row=np.array([0,1,1],np.int32); nbr=np.array([1],np.int32); count=len(weights); out=np.full((2,3),123,np.float32); scale=np.full(3,123,np.float32)
    if reason=='count': count-=1
    if reason=='row': row[1]=2
    if reason=='neighbor': nbr[0]=2
    if reason=='nan': x[0,0]=np.nan
    assert f(2,1,row,nbr,x,weights,count,log,out,scale)!=0 and np.all(out==123) and np.all(scale==123); checks+=1
print(f'{checks} PASS; max absolute error={maxerr:.8g}; torch={torch.__version__}; synthetic weights, CPU only')
# Full proposal including history, pin masking, normalization and exponentiation.
pf=c.CDLL(str(Path(__file__).with_name('libnedo_cpu.so'))).nedo_propose_v2
bp=np.ctypeslib.ndpointer(dtype=np.uint8,flags='C_CONTIGUOUS')
pf.argtypes=[c.c_int,c.c_int,ip,ip,bp,fp,fp,fp,fp,c.c_int,fp,fp,fp];pf.restype=c.c_int
rng=np.random.default_rng(812); maxerr=0; count=0
for n in [1,2,9,64,257]:
    row=np.arange(n+1,dtype=np.int32);nbr=np.roll(np.arange(n,dtype=np.int32),1)
    for mode in ['none','some','all']:
        pins=np.zeros(n,np.uint8) if mode=='none' else np.ones(n,np.uint8) if mode=='all' else (np.arange(n)%2==0).astype(np.uint8)
        for magnitude in [0,1e-30,1e-4,1,1e30]:
            g=(rng.normal(size=(n,3))*magnitude).astype(np.float32); prev=rng.normal(size=(n,3)).astype(np.float32); accepted=rng.normal(size=(n,3)).astype(np.float32)*.001; log=np.array([-20,-9,-4],np.float32)
            m=torch.from_numpy(pins.astype(bool))[:,None]; gt=torch.from_numpy(g).masked_fill(m,0); peak=gt.abs().amax(); tiny=torch.finfo(gt.dtype).tiny; scaled=gt/torch.where(peak>0,peak,torch.ones_like(peak)); rms=(peak*(scaled.square().sum()/max(1,int((~m).sum())*3)).clamp_min(tiny).sqrt()).clamp_min(tiny)
            soft=lambda v:10*torch.tanh(v/10)
            features=torch.cat([soft(gt/rms),soft(torch.from_numpy(prev).masked_fill(m,0)/rms),soft(torch.from_numpy(accepted).masked_fill(m,0)/torch.from_numpy(log).exp().clamp_min(tiny))],-1)
            with torch.no_grad(): d,s=model(features,torch.from_numpy(row).long(),torch.from_numpy(nbr).long(),torch.from_numpy(log)); expected=(d*s.exp()).masked_fill(m,0).numpy()
            out=np.full((n,3),np.nan,np.float32); ls=np.full(3,np.nan,np.float32)
            assert pf(n,len(nbr),row,nbr,pins,g,prev,accepted,weights,len(weights),log,out,ls)==0
            np.testing.assert_allclose(out,expected,atol=1e-7,rtol=5e-5);np.testing.assert_allclose(ls,s.numpy(),atol=3e-6,rtol=3e-5);maxerr=max(maxerr,float(np.max(np.abs(out-expected))));count+=1
print(f'{count} proposal parity PASS; max absolute displacement error={maxerr:.8g}')
