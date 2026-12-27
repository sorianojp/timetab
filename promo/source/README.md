# TimeTab promo video

The video is a web page (`index.html`, `ad.js`) drawn frame by frame. `screens/` has real screens of the app with an example schedule. `music.py` makes the music and sounds, so nothing in it is licensed from anyone. Needs Node, Google Chrome, ffmpeg and Python with numpy.

Run these in this folder:

1. `python music.py` writes `raw.wav`.
2. `ffmpeg -i raw.wav -af "volume=6.4dB,aresample=192000,alimiter=limit=0.84:level=false:attack=2:release=60,aresample=48000" music.wav`
3. `node render.mjs video tall 60 4` (or `wide`) writes the parts in `seg/`.
4. `ffmpeg -f concat -safe 0 -i seg/tall.txt -i music.wav -map 0:v -map 1:a -c:v libx264 -crf 18 -pix_fmt yuv420p -c:a aac -b:a 256k -t 35 -movflags +faststart ../timetab-ad-tall.mp4`

`node render.mjs still tall 5.7,12.8` draws single moments into `st/`, to check a change quickly.

## The version with a voice

A voice explains each feature, and the animation waits for it (50 seconds). The voice is Heart (`af_heart`) from Kokoro, a free voice with the Apache 2.0 license. The words are in `script.json`, the recordings in `voice/`.

1. To record again: `npm install kokoro-js@1.2.1`, then `node say.mjs script.json voice af_heart`. The first time, it downloads about 165 MB. A line can come out empty; the script tries it again by itself.
2. `python timeline.py` times the lines and the scenes. It expects 14 lines; if you add or remove one, change this file too.
3. `python music.py explain`, then `python mix.py`, writes `rawxv.wav`: the music with the voice on top.
4. `ffmpeg -i rawxv.wav -af "volume=3.06dB,aresample=192000,alimiter=limit=0.80:level=false:attack=2:release=60,aresample=48000" musicxv.wav`
5. `node render.mjs video tall 60 4 explain` (or `wide`), then step 4 of the first list with `musicxv.wav`, `-t 50` and the name `../timetab-ad-tall-voice.mp4`.
