"""Exercises slim ffmpeg through yt-dlp's own postprocessors. Usage: test_ytdlp.py <slim ffmpeg.exe>"""
import os, subprocess, sys, tempfile
from yt_dlp import YoutubeDL
from yt_dlp.postprocessor import FFmpegExtractAudioPP

slim = sys.argv[1]
full = "ffmpeg"  # full build from choco, used only to make fixtures
tmp = tempfile.mkdtemp()
def run(*a): subprocess.run(a, check=True)
v, a = os.path.join(tmp, "v.mp4"), os.path.join(tmp, "a.m4a")
run(full, "-y", "-f", "lavfi", "-i", "testsrc=d=2:s=320x240:r=25", "-c:v", "libx264", "-pix_fmt", "yuv420p", "-an", v)
run(full, "-y", "-f", "lavfi", "-i", "sine=d=2", "-c:a", "aac", a)

ydl = YoutubeDL({"ffmpeg_location": slim, "quiet": True})
fails = []
# merge via stream copy (same arguments yt-dlp's merger uses)
out = os.path.join(tmp, 'merged.mp4')
r = subprocess.run([slim, "-y", "-i", v, "-i", a, "-c", "copy", "-map", "0:v:0", "-map", "1:a:0", out], capture_output=True, text=True)
print("merge", r.returncode); 
if r.returncode: fails.append("merge"); print(r.stderr[-500:])

for codec in ["mp3", "m4a", "opus", "vorbis", "flac", "wav", "aac"]:
    src = os.path.join(tmp, f"in_{codec}.m4a"); open(src, "wb").write(open(a, "rb").read())
    pp = FFmpegExtractAudioPP(ydl, preferredcodec=codec, preferredquality="5")
    try:
        files, _ = pp.run({"filepath": src, "ext": "m4a"})
        ok = True
    except Exception as e:
        ok = False; print(codec, "ERR", e)
    print(codec, "OK" if ok else "FAIL")
    if not ok: fails.append(codec)

print("size bytes", os.path.getsize(slim))
sys.exit(1 if fails else 0)
