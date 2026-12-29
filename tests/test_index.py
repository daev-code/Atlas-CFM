"""Loads Atlas-CFM in the loose mock client and times its index build, frame by frame."""
import re,time; from pathlib import Path; import lupa.lua51 as lupa
T=Path(__file__).resolve().parent; A=T.parent/'Atlas-CFM'
L=lupa.LuaRuntime(encoding='utf-8'); L.execute((T/'mock.lua').read_text(encoding='utf-8'))
g=L.globals(); clock=time.perf_counter; g.pyclock=lambda: clock()*1000
L.execute(r'''debugprofilestop=pyclock WorldFrame=CreateFrame("Frame","WorldFrame") function geterrorhandler() return function(e) print("ERR",e) end end
function LibStub() end reads=0
local mt=getmetatable(UIParent) local old=mt.__index mt.__index=function(t,k) if k=="SetHyperlink" then return function() reads=reads+1 local t0=debugprofilestop() while debugprofilestop()-t0<.1 do end end end return old(t,k) end ''')
load=L.eval('function(s,n) local f,e=loadstring(s,n) if not f then return e end local ok,m=pcall(f,"Atlas-CFM",{}) if not ok then return m end end')
fails=[]
def refs(f):
    t=f.read_text(encoding='utf-8-sig',errors='replace')
    if f.suffix=='.lua':
        e=load(t,'@'+f.name)
        if e: fails.append(str(e)[:140])
    else:
        its=[l.strip() for l in t.splitlines() if l.strip() and not l.startswith('#')] if f.suffix=='.toc' else re.findall(r'<(?:Script|Include)\s+file="([^"]+)"',t)
        for i in its: refs(f.parent/i.replace('\\','/'))
refs(A/'Atlas-CFM.toc'); print('files that failed in the mock',len(fails),fails[:6])
g.idx=L.eval('AtlasCFM.DataIndex or AtlasCFM.LootDataIndex or DataIndex')
L.execute(r'''
AtlasCFMOptions=nil local n0=#frames local D=idx D.BuildIndex(true)
local worst,total,used,spikes=0,0,0,0
for i=1,40000 do now=now+.03 local t0=debugprofilestop()
 for j=1,#frames do local f=frames[j] if f.s.OnUpdate and f.shown and (j>n0 or f.name=="AtlasCFMTimerFrame") then local ok,e=pcall(f.s.OnUpdate,f,.03) if not ok then print("err",e) end end end
 local ms=debugprofilestop()-t0 total=total+ms used=used+1 if ms>worst then worst=ms end if ms>16 then spikes=spikes+1 end if D.isIndexed then break end end
local function count(t) local n=0 for _ in pairs(t) do n=n+1 end return n end
print(("done %s, %d frames, total %.0f ms, worst frame %.1f ms, frames over 16 ms: %d, tooltips %d"):format(tostring(D.isIndexed),used,total,worst,spikes,reads))
print("sources",count(D.SourceCache),"locations",count(D.LocationCache),"skills",count(D.SkillCache),"names",count(D.NameToID))
''')
L.execute('''local function count(t) local n=0 for _ in pairs(t) do n=n+1 end return n end
assert(idx.isIndexed,"the index is finished") assert(count(idx.SourceCache)>10000 and count(idx.LocationCache)>10000,"sources and locations found")''')
assert len(fails)==4,fails # four window files need more of the client than the mock has
