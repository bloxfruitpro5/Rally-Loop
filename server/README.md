# RallyLoop analysis server

Local Flask server that runs MediaPipe pose estimation on a swing video.
Plan reference: `plan.md` section 2.2.

## One-time setup (Windows, PowerShell)

Install 64-bit Python 3.12 or 3.13 from python.org (tick "Add python.exe to PATH"), then:

```powershell
cd server
python -m venv .venv
.\.venv\Scripts\Activate.ps1      # if blocked: Set-ExecutionPolicy -Scope CurrentUser RemoteSigned
pip install -r requirements.txt
python download_model.py          # fetches models/pose_landmarker_full.task (~9 MB)
```

macOS/Linux: same steps, but activate with `source .venv/bin/activate`.

## Run

```powershell
.\.venv\Scripts\Activate.ps1
python app.py
```

The server listens on http://localhost:5000.

## Try it

```powershell
curl.exe http://localhost:5000/health
curl.exe -F "video=@C:\path\to\swing.mp4" -F "stroke=fh" http://localhost:5000/analyze
```

## See it in the app

With the server running, open a second terminal:

```powershell
cd app
flutter run -d chrome
```

Then go to Train > Record my attempt > Upload a swing video. The app calls `http://localhost:5000`. To use another address, add `--dart-define=API_BASE_URL=http://192.168.1.20:5000`.

## API

`GET /health` returns `{"status": "ok", "modelLoaded": true}`.

`POST /analyze` takes multipart form data:

- `video`: the clip (.mp4 or .mov)
- `stroke`: one of `fh`, `bh`, `serve`, `return` (the stroke ids used in the app)

It returns JSON like this:

```json
{
  "stroke": "fh",
  "video": {"width": 1080, "height": 1920, "fps": 30.0},
  "frameCount": 45,
  "framesWithPose": 43,
  "landmarkNames": ["nose", "left_eye_inner", "..."],
  "frames": [
    {"tMs": 0,
     "landmarks": [[x, y, z, visibility], "... 33 points ..."],
     "angles": {"right_elbow": 152.3, "right_knee": 141.0, "...": null}}
  ],
  "matchPercent": null
}
```

- `x` and `y` are 0 to 1, relative to the video's width and height, so they can be drawn straight onto the video.
- Frames are sampled at about 15 fps (max 300 frames).
- An angle is `null` when MediaPipe can't see that joint clearly.
- `matchPercent` stays `null` until scoring against a reference swing is added.

## Phone testing

`localhost` only works from the same PC (and the Flutter web build). An Android emulator reaches this PC at `http://10.0.2.2:5000`. A real phone needs the PC's LAN IP, for example `http://192.168.1.20:5000`, and Python allowed through Windows Firewall.

## Troubleshooting

- `DLL load failed` when importing mediapipe on Windows: install the Microsoft Visual C++ Redistributable (x64).
- `libEGL.so.1` missing on Linux: `sudo apt install libegl1 libgles2`.
- Don't `pip install opencv-python` as well. mediapipe already installs `opencv-contrib-python`, and the two clash.
