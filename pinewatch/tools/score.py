"""Render the original Pinewatch score and foley. No samples are used.
Requirements: Python 3, NumPy, SciPy, ffmpeg with libvorbis.
"""
from pathlib import Path
import subprocess
import wave
import numpy as np
from scipy.signal import butter, sosfilt

OUT = Path(__file__).resolve().parents[1] / "audio"
OUT.mkdir(exist_ok=True)
RATE = 32000
rng = np.random.default_rng(137826)
tau = 2 * np.pi


def time(duration):
    return np.arange(round(duration * RATE)) / RATE


def noise(t, limits):
    return sosfilt(butter(2, limits, 'bandpass', fs=RATE, output='sos'), rng.standard_normal(len(t)))


def osc(t, f, bend=0., speed=0.065):
    return np.sin(tau * (f * t + bend * speed * (1 - np.exp(-t / speed))))


def env(t, attack=.002, decay=.16, tail=.025):
    return (1 - np.exp(-t / attack)) * np.exp(-t / decay) * np.minimum(1., (t[-1]-t) / tail)


def hz(n):
    return 440 * 2 ** ((n-69)/12)


def timbre(note, length, kind):
    f = hz(note)
    t = time(length + (.34 if kind in ('bell', 'pluck') else .04))
    mod = np.sin(tau * 5.3*t)
    if kind == 'bell':
        y = (osc(t, f) + .41 * osc(t, 2.01 * f) + .17 * osc(t, 3.99 * f) * np.exp(-t * 9))
        return y * env(t, .004, .32, .14)
    if kind in ('pluck', 'bass'):
        phase = tau*f*t + .2 * (1 - np.exp(-t * 18))
        y = np.sin(phase) + .47 * np.sin(2 * phase) + .26*np.sin(3 * phase + .19)
        y += .28 * np.exp(-t*13) * (np.sin(4.01 * phase) + np.sin(5 * phase))
        y += .021 * np.sin(phase * .997)
        y += .17 * noise(t, [1000,4100]) * np.exp(-t*70)
        return y * env(t, .0024, .171 if kind == 'pluck' else .29, .08)
    if kind == 'flute':
        phase = tau*f*t+.174*mod*np.minimum(1.,t*8.)-.33*np.exp(-t*33)
        y = np.sin(phase) + .26*np.sin(2*phase) + .12*np.sin(3*phase) + .031*noise(t,[1050,4900])
        return y * env(t,.026,2.,.105)*(.9+.08*mod)
    # Sum three slightly detuned banks with a moving low-pass envelope.
    y = np.zeros(len(t))
    for detune in (.997,1.,1.004):
        phase = tau*f*t*detune+.16*mod
        for h in range(1, 8):
            y += np.sin(h*phase+.11*h) / (h ** 1.21)
    return y * env(t,.049,1.25,.18) / 3.


def percussion(name):
    if name == 'tap':
        t = time(.115)
        return (osc(t, 467,315,.009)+.46*osc(t,954,-110,.02)+.25*noise(t,[650,5300]))*env(t,.0007,.022)
    if name == 'hat':
        t = time(.16)
        return noise(t,[4400,12900])*env(t,.002,.043)
    if name == 'snare':
        t = time(.27)
        return (noise(t,[880,7300])+.6*osc(t,174,110,.023))*env(t,.001,.073)
    t = time(.48)
    return (osc(t,66,158,.031)+.39*osc(t,132,106,.018)+noise(t,[60,310])*.7)*env(t,.001,.119)


def add(y, start, x, amp=1., pan=0.):
    first = round(start * RATE)
    end = min(len(y),first+len(x))
    sample = x[:end-first]
    if y.ndim==2:
        y[first:end] += sample[:,None] * amp * np.sqrt([1-pan,1+pan])
    else:
        y[first:end] += sample * amp


def wav(name, y):
    y = y * (.87 / np.max(np.abs(y)))
    with wave.open(str(OUT / (name + '.wav')), 'wb') as file:
        file.setparams((1,2,RATE,len(y),'NONE','not compressed'))
        file.writeframes(np.round(y*32767).astype('<i2').tobytes())


# Chords are voiced independently from the two eight-bar melodic phrases.
MOTIF = [
    [1,None,4,5,None,3,2,None],[0,2,4,None,2,None,None,1],
    [3,5,6,None,5,3,None,2],[1,None,None,4,3,0,-1,None],
    [0,None,3,2,None,0,4,5],[4,1,None,None,-1,0,1,None],
    [2,None,6,5,3,None,4,2],[1,None,0,-1,None,1,2,None],
    [4,None,6,None,8,7,4,None],[2,4,5,None,4,2,1,0],
    [-1,None,2,5,4,None,3,None],[2,3,2,None,None,0,-1,None],
    [5,4,1,None,2,3,6,None],[5,None,4,None,2,1,None,3],
    [0,1,3,4,None,2,1,None],[2,None,0,None,None,-1,None,0],
]
HARMONY = [0,4,5,2,3,0,1,4,5,2,3,0,1,5,4,0]


def score(name, key, intervals, bpm, bars, weight):
    beat = 60. / bpm
    length = round(RATE * beat * 4 * bars)
    track = np.zeros((length + 2*RATE, 2))
    kit = {k: percussion(k) for k in ('tap','hat','snare','kick')}

    def pitch(n):
        return key + intervals[n % 7] + 12 * (n // 7)

    def note(start, n, span, voice, amp, pan):
        sound = timbre(pitch(n),beat*span,voice)
        add(track, start*beat, sound, amp, pan)

    for i in range(bars):
        bar = i*4
        root = HARMONY[(i + 4*weight) % 16]
        rhythm = MOTIF[(i + 4*weight) % 16]
        for j, degree in enumerate(rhythm):
            if degree is None:
                continue
            duration = 1.34 if j<7 and rhythm[j+1] is None else .67
            if weight==2 and j in (2,6): degree += 2
            voice = 'flute' if (i//4 + weight)%2 == 0 else 'pluck'
            lead = degree + (7 if voice == 'pluck' and weight<2 else 0)
            note(bar + j/2, lead, duration, voice, .176 if voice=='flute' else .208, .06)
            if j in (0,4) and i%2==0:
                note(bar+j/2,degree+7,1.,'bell',.056,-.29)
        for j in range(8):
            if weight<2 and j in (2,6) and i%4<2: continue
            delta = [0,4,2,7,4,2,4,7][j]
            note(bar+j/2+.009, root+delta-7,.47,'pluck',.133 if j%2==0 else .102,(-1)**j*.39)
        for j in ([0,2.5] if weight==0 else [0,1.5,2.,3.5]):
            note(bar+j,root-14+(4 if j>2 else 0),.67,'bass',.258,0.)
        for j in (0,2,4):
            if weight==2 or i%8>=4:
                note(bar,root+j-7,3.97,'strings',.057, .46 if j==2 else -.46)
        for j in range(8):
            step = beat*(bar+j/2)
            gain = [.4,.79,1.05][weight]
            if i>=4 or weight>0:
                add(track,step,kit['hat'],gain*(.079 if j%2 else .043),.54)
                if j in [0,4] or (j==3 and (i%2 or weight>1)):
                    add(track,step,kit['kick'],gain*.315)
                if j in [2,6]:
                    add(track,step,kit['snare' if weight else 'tap'],gain*.17,-.26)
            if j in (3,7) and i%2:
                add(track,step,kit['tap'],.061,-.47)
        if i%4==3 and weight:
            for j in range(4):
                add(track,(bar+3+j/4)*beat,kit['snare'],.061+j*.034,-.31)
    # Fold tails before applying a circular stereo room to remove the loop seam.
    mix = track[:length].copy()
    mix[:2*RATE] += track[length:]
    for delay, amount in [(.043,.127),(.096,.093),(.175,.082),(.312,.071),(.423,.035)]:
        mix += np.roll(mix[:,::-1],round(delay*RATE),axis=0) * amount
    mix = np.tanh(mix*1.47)
    mix *= .89 / np.max(np.abs(mix))
    subprocess.run(['ffmpeg','-v','error','-nostdin','-y','-f','f32le','-ar',str(RATE),'-ac','2','-i','-',
                    '-c:a','libvorbis','-q:a','4','-fflags','+bitexact','-flags:a','+bitexact',str(OUT/(name+'.ogg'))],
                   input=mix.astype('<f4').tobytes(),check=True)
    print(name,round(length/RATE,2),'seconds',flush=True)


def flourish(name, notes, step, length, voice='bell'):
    y = np.zeros_like(time(length))
    for i,n in enumerate(notes):
        add(y,i*step,timbre(n,.43,voice),.63 if i else .49)
        if name in ('win','lose','gift','boss'):
            add(y,i*step,timbre(n-12,.65,'strings'),.41)
            if i%3==0: add(y,i*step,percussion('kick'),.39)
    wav(name,y)


def foley():
    wav("click",percussion("tap"))
    for item in [
        ('okay',[69,76],.063,.49),('coins',[88,92,95],.057,.61),('clear',[69,76,78,81],.1,.91),
        ('bell',[83,90],.16,1.21),('gift',[62,66,69,78,73,81],.09,1.55),
        ('win',[62,69,74,78,76,78,81,85,86],.145,2.24),
        ('lose',[61,57,56,54,49],.237,1.92,'pluck'),('boss',[50,51,45,38],.19,1.6,'strings'),
        ('heal',[71,74,76,83,86],.105,1.22),('counter',[78,83,88,95],.064,.89),
        ('go',[55,62,67],.106,.78,'strings'),('build',[57,64,73],.069,.52,'pluck'),
        ('chill',[91,98,95,100],.045,.54),('deny',[52,49],.055,.31,'pluck')
    ]:
        flourish(*item)
    t = time(.205)
    wav('pop', (osc(t,362,532,.023)+.3*osc(t,181,266,.023))*env(t,.001,.048))
    wav('bolt', (osc(t,644,2071,.045)*.42+noise(t,[1650,4800]))*env(t,.002,.031))
    wav('poison', (osc(t,811,-645,.048)+noise(t,[1620,2450])*.55)*env(t,.005,.056))
    wav('laser', (osc(t,661,470,.103)+.39*osc(t,1340,900,.1))*env(t,.021,.072))
    wav('wood', (noise(t,[260,1250])+osc(t,145,172,.024)) * env(t,.001,.028))
    t = time(.51)
    wav('cannon',(noise(t,[42,520])*1.87+osc(t,72,393,.025)+noise(t,[640,1422])*.33)*env(t,.001,.098))
    wav('zap',(noise(t,[465,5680])+.316*osc(t,190,7301,.013))*env(t,.001,.088)*(.76+.42*np.sin(tau*47*t)))
    wav('jump', (osc(t,989,-748,.193)*.347+noise(t,[460,1980]))*env(t,.064,.139))
    wav('leak',(osc(t,157,238,.131)+osc(t,143,195,.23)) * env(t,.001,.187))
    t = time(1.12)
    wav('wind',noise(t,[420,2580])*env(t,.17,.44,.326)*(.63+.24*np.sin(tau*7*t)))
    wav('boom',(noise(t,[55,426])*2.68+noise(t,[650,1440])*.52+osc(t,44,253,.036)*.69)*env(t,.003,.271))
    wav('rewind',(osc(t,347,461,.42)+osc(t,697,912,.49)+noise(t,[760,2290]))*env(t,.08,.397,.26)*(.75+.27*np.sin(tau*13*t)))


if __name__ == "__main__":
    foley()
    score("home",62,[0,2,4,5,7,9,11],96,16,0)
    score("patrol",60,[0,2,4,5,7,9,10],122,24,1)
    score("siege",62,[0,2,3,5,7,8,10],137,16,2)
