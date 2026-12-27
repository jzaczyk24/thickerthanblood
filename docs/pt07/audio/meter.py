import subprocess as sp,re,sys,pathlib as p,statistics as st
for f in sys.argv[1:]:
 log=sp.run(['ffmpeg','-nostats','-i',f,'-af','ebur128=peak=true','-f','null','-'],capture_output=True,text=True).stderr
 frames=[(float(t),float(s)) for t,s in re.findall(r't:\s*([\d.]+).*?S:\s*(-?[\d.]+)',log) if float(t)>=2.99]
 a=log.split('Summary:')[-1]
 print(p.Path(f).name,frames[-1][0],re.findall(r'(?:I:|LRA:|Peak:)\s*(-?[\d.]+)',a),max(s for t,s in frames),[round(st.median(v),1) for l,h in [(0,12),(12,24),(24,48),(48,999)] if (v:=[s for t,s in frames if l<t<=h])])
