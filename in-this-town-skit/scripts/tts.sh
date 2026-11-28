#!/bin/bash
# Generate each voice line with macOS `say`, then pitch + speed it up for the "Roblox kid" voice.
set -e
cd "$(dirname "$0")/.."
VOICE=${VOICE:-Samantha}
node -e 'for (const l of require("./scripts/lines.json")) console.log(l.id+"\t"+l.text)' | while IFS=$'\t' read -r id text; do
  say -v "$VOICE" -r 155 -o "public/vo/$id.aiff" "$text"
  ffmpeg -y -loglevel error -i "public/vo/$id.aiff" \
    -af "asetrate=22050*1.28,aresample=44100,atempo=1.08,silenceremove=start_periods=1:start_threshold=-50dB,areverse,silenceremove=start_periods=1:start_threshold=-50dB,areverse,volume=1.6" \
    -ar 44100 -ac 2 "public/vo/$id.wav"
  rm "public/vo/$id.aiff"
done
# durations -> src/vo-durations.json
node -e '
const {execSync}=require("child_process");const fs=require("fs");
const lines=require("./scripts/lines.json");
const out=lines.map(l=>({...l,duration:parseFloat(execSync(`ffprobe -v error -show_entries format=duration -of csv=p=0 public/vo/${l.id}.wav`).toString())}));
fs.writeFileSync("src/vo.json",JSON.stringify(out,null,1));console.log(out.map(o=>o.id+" "+o.duration.toFixed(2)).join("\n"));'
