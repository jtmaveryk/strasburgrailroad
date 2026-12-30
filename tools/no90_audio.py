import numpy as np, scipy.signal as s, imageio_ffmpeg, subprocess, pathlib,sys
filename = 'Strasburg Railroad 90 OPEN AIR 4th of July.m4a'
src = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else pathlib.Path.home() / 'Downloads' / filename
if not src.is_file():
    raise SystemExit('Supply the original recording as the first argument to tools/no90_audio.py')
out=pathlib.Path('audio/90')
out.mkdir(exist_ok=True,parents=True)
exe=imageio_ffmpeg.get_ffmpeg_exe()
sr=44100
ranges=[(0,10),(42,60),(142,160),(200,210),(748,752)]
def read(a,b):
    y=subprocess.check_output([exe,'-loglevel','error','-ss',str(a),'-i',str(src),'-vn','-t',str(b-a),'-ac','1','-ar',str(sr),'-f','f32le','pipe:1'])
    return np.frombuffer(y,'<f4')
def filtered(x,cutoff=80,order=4):
    return s.sosfiltfilt(s.butter(order,cutoff,fs=sr,btype='highpass',output='sos'),x)
import json
from scipy.io import wavfile
segments={}
bank=[]
def add(key,x,fade=(.005,.02),target=.175):
    x=x.copy()
    n,m=[int(q*sr) for q in fade]
    x[:n]*=np.linspace(0,1,n)
    x[-m:]*=np.linspace(1,0,m)
    x=np.tanh(x*target/np.sqrt(np.mean(x**2)))*.94
    start=sum(map(len,bank))/sr
    segments[key]=[round(start,5),round(start+len(x)/sr,5)]
    bank.extend([x,np.zeros(round(.25*sr))])
def looped(key,a,b,xlen,hp):
    x=filtered(read(a,b+xlen),hp)
    n=int(xlen*sr)
    w=np.linspace(0,np.pi/2,n)
    x[:n]=x[:n]*np.sin(w)+x[-n:]*np.cos(w)
    add(key,x[:-n],(.002,.002))
# Short mono regions, separated by 250 ms of silence. Match the pump stroke across the loop.
looped('Pump',2.22,5.676,.13,105)
# High-frequency cylinder drain rush with low-frequency passenger noise and sustained bell tones suppressed.
x=filtered(read(51.88,55.57),2000,6)
f,t,z=s.stft(x,sr,nperseg=2048,noverlap=1536)
power=np.median(np.abs(z),axis=1)
from scipy.ndimage import median_filter
z*=np.minimum(1,median_filter(power,31)*1.4/(power+1e-10))[:,None]
x=s.istft(z,sr,nperseg=2048,noverlap=1536)[1]
add('Start',x,(.14,.58),.102)
for name,starts,n in [('Power',[150.32,150.53,150.74,150.95],.212),('Slow',[203.35,203.59,203.83,204.04],.223)]:
    for i,a in enumerate(starts):
        x=filtered(read(a,a+n),61)
        add(name+str(i+1),x,(.021,.045),.225)
# Retain the first distinct bell stroke and its decay.
x=filtered(read(749.53,750.62),540)
f,t,z=s.stft(x,sr,nperseg=4096,noverlap=3584)
noise=np.median(np.abs(z[:,:9]),axis=1)[:,None]
z*=np.clip(1-1.6*noise/(1e-9+np.abs(z)),.045,1)
x=s.istft(z,sr,nperseg=4096,noverlap=3584)[1]
add('Bell',x,(.07,.125),.134)
pcm=np.concatenate(bank)
path=out/'Strasburg No 90 - Steam Locomotive Sound Set.wav'
wavfile.write(path,sr,(pcm*32767).astype('<i2'))
(out/'regions.json').write_text(json.dumps(segments,indent=2))
print(path, len(pcm)/sr,path.stat().st_size,segments)
