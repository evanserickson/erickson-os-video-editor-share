"""Transcribe one video with ElevenLabs Scribe (word timings) -> JSON.
Extracts audio first. Usage: transcribe_one.py <video> <out.json> [lang=eng]"""
import sys, json, subprocess, pathlib, urllib.request, urllib.error
ENV = pathlib.Path.home() / "Developer/video-use/.env"
key = next((l.split("=",1)[1].strip() for l in ENV.read_text().splitlines()
            if l.startswith("ELEVENLABS_API_KEY=")), None)
vid, out = sys.argv[1], sys.argv[2]
lang = sys.argv[3] if len(sys.argv) > 3 else "eng"
wav = "/tmp/_scribe_in.mp3"
subprocess.run(["ffmpeg","-y","-i",vid,"-vn","-ac","1","-ar","44100",wav,"-loglevel","error"], check=True)
boundary = "----vu-scribe1"
parts = []
def field(n,v): parts.append(f"--{boundary}\r\nContent-Disposition: form-data; name=\"{n}\"\r\n\r\n{v}\r\n".encode())
field("model_id","scribe_v1"); field("language_code",lang); field("timestamps_granularity","word")
data = open(wav,"rb").read()
parts.append((f"--{boundary}\r\nContent-Disposition: form-data; name=\"file\"; filename=\"a.mp3\"\r\n"
              f"Content-Type: audio/mpeg\r\n\r\n").encode() + data + b"\r\n")
parts.append(f"--{boundary}--\r\n".encode())
req = urllib.request.Request("https://api.elevenlabs.io/v1/speech-to-text", data=b"".join(parts), method="POST")
req.add_header("xi-api-key", key); req.add_header("Content-Type", f"multipart/form-data; boundary={boundary}")
try:
    d = json.load(urllib.request.urlopen(req, timeout=600))
    json.dump(d, open(out,"w"), ensure_ascii=False)
    print("words:", len([w for w in d.get("words",[]) if w.get("type")=="word"]), "| dur:", d.get("audio_duration_secs"))
except urllib.error.HTTPError as e:
    sys.exit(f"HTTP {e.code}: {e.read().decode()[:400]}")
