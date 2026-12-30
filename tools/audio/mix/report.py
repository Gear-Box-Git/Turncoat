"""How far lines that matter stand above everything else, from the buses record.gd wrote.
Audibility runs from 0 to 1 over a signal 12 dB under to 12 dB over the rest, in third-octave bands
weighted for speech. It says nothing about whether the mix is pleasant."""
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from dsp import lufs, SR
from scipy import signal
FC=[250,315,400,500,630,800,1000,1250,1600,2000,2500,3150,4000,5000]
def load(p,b):
    return np.fromfile(f'{p}.{b}.f32','<f4').reshape(-1,2).astype(float)
def bands(x):
    f,t,z=signal.stft(x.mean(1),SR,nperseg=2048,noverlap=1024); p=abs(z)**2
    return np.array([p[(f>=c/2**(1/6))&(f<c*2**(1/6))].sum(0) for c in FC])
def db(x): return 10*np.log10(x+1e-12)
for p in sys.argv[1:]:
    g=json.load(open(p+'.json')); s={b:load(p,b) for b in ['Music','Sfx','Voice','Ambience','Reverb','Speech','Master']}
    n=min(map(len,s.values())); s={b:x[:n]*(1 if b=='Master' else 10**(g[b]/20)) for b,x in s.items()}
    # Voice bus holds Speech too
    vg=10**(g['Voice']/20); sp=s['Speech']*vg; s['Speech']=sp; other=s['Voice']-sp; s['Voice']=other
    print(p.split('/')[-1], g['track'], 'cam',g['cam'][:4],'lost',g['disc'],'%.0fs'%(n/SR), g['loops'][:160])
    print('   LUFS ', ' '.join(f'{b} {lufs(x):.1f}' for b,x in s.items() if abs(x).max()>1e-6), ' peak %.1f'%(20*np.log10(abs(s['Master']).max())))
    V=bands(sp); M={b:bands(s[b]) for b in('Music','Sfx','Voice','Ambience','Reverb')}
    tot=sum(M.values()); act=V.sum(0)>V.sum(0).max()*10**-1.8
    snr=db(V)-db(tot); sii=np.clip((snr+12)/24,0,1)
    w=np.array([.6,.7,.8,.9,1,1,1,1.05,1.1,1.1,1,.8,.6,.4]); w/=w.sum()
    # per line
    on=np.flatnonzero(act); lines=np.split(on,np.flatnonzero(np.diff(on)>25)+1)
    a=[(w@sii[:,l]).mean() for l in lines if len(l)>8]
    lv=[db(V[:,l].sum(0).mean())-db(tot[:,l].sum(0).mean()) for l in lines if len(l)>8]
    print('   audibility per line', ' '.join('%.2f'%x for x in a),'| level over the rest dB',' '.join('%.0f'%x for x in lv))
    print('   what covers it (share)',' '.join(f'{b} {M[b][:,act].sum()/tot[:,act].sum():.2f}' for b in M))
