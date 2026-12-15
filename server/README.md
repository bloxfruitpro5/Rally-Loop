# RallyLoop analysis server

Local Flask server that runs MediaPipe pose estimation on a swing video and scores each swing against pro reference swings.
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
curl.exe -F "video=@C:\path\to\swing.mp4" -F "stroke=fh" -F "hand=right" http://localhost:5000/analyze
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
- `hand` (optional): `right` (default), `left`, or `auto`. Left-handed swings are mirrored before scoring.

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
     "angles": {"right_elbow": 152.3, "right_knee": 141.0, "...": null},
     "cut": false}
  ],
  "matchPercent": 84,
  "scoring": {
    "available": true, "hand": "right", "referenceSwings": 2,
    "matchPercent": 84, "bestSwing": 0, "consistency": null,
    "swings": [
      {"startMs": 400, "backswingMs": 1100, "contactMs": 1300, "finishMs": 1600,
       "matchPercent": 84, "motionScore": 86, "positionScore": 81,
       "phaseScores": {"preparation": 80, "forward": 88, "follow": 85},
       "featureScores": {"hit_elbow": 79, "knee_flex": 90, "...": 0},
       "metrics": [
         {"id": "contact_elbow", "label": "Elbow angle at contact", "unit": "°",
          "value": 118.4, "reference": 140.4, "delta": -22.0, "score": 64}
       ],
       "largestDeviation": {"metric": "contact_elbow", "title": "Cramped elbow at contact",
                            "detail": "Your hitting arm is more bent than the pros at contact..."}}
    ]
  }
}
```

- `x` and `y` are 0 to 1, relative to the video's width and height, so they can be drawn straight onto the video.
- Frames are sampled at up to 60 fps (max 600 frames). Film at 60 fps if you can: contact lasts only a few frames.
- An angle is `null` when MediaPipe can't see that joint clearly.
- `cut` is true when the camera cut to a new shot just before this frame.
- `matchPercent` is the average over the swings found, or `null` when none were (`scoring.reason` says why, for example "This looks like a backhand, not a forehand."). Serve and return have no pro reference yet, so `scoring.available` is false for them.

## How scoring works

Code: `swing_metrics.py` (finding swings) and `scoring.py` (comparing them). Pro references: `references/fh.json` and `references/bh.json`.

1. **Find each swing.** Positions are measured in torso lengths, so camera distance doesn't matter. A forehand sweeps the racket hand from the racket side of the body across to the other side; a backhand sweeps the other way. Each big sweep is a swing: its two ends are the **backswing** and the **finish**, **contact** is where the hand reaches 75% of its top speed, and the **preparation** starts where the hand began moving back. None of this depends on frame rate, so slow-motion pro clips and real-time phone clips are measured the same way.
2. **Line swings up in time.** Each phase (preparation, forward swing, follow-through) is stretched to a fixed number of samples.
3. **Motion match (60%).** Nine body features (both elbows, both shoulders, knee bend, shoulder turn, hip-shoulder separation, wrist height and reach) are compared with the pro average at every sample.
4. **Key positions (40%).** Shoulder turn on the take-back, knee bend while loading, hip-shoulder separation, elbow angle, height and distance at contact, and follow-through height. The biggest gap becomes the written tip.

Every gap is divided by a tolerance (how much the pros vary, plus a fixed floor) and turned into a 0 to 100 score: one tolerance off scores 80, two score 41. Shoulder turn is read from how narrow the shoulders look, so film from in front of or behind the player, like the pro clips. Distances shown in inches assume an 18 in torso, so treat them as estimates.

On the pro clips themselves the reference forehands and backhands score 93 to 95. A forehand sent as a backhand (or the other way round) is caught and not scored.

## Rebuild the pro references

The reference clips stay out of git. Put them in a folder (Downloads by default), list them in `SOURCES` at the top of `build_references.py`, then:

```powershell
python build_references.py --videos C:\Users\you\Downloads
```

It finds every swing in each clip, averages them, and rewrites `references/<stroke>.json`. Today's references come from `tennis_test2.mp4` (top half of the split screen; the bottom half replays the same swing) and `tennis_test3.mp4` for the forehand, and `tennis_test4.mp4` for the backhand. With only two swings per stroke the tolerances lean on the fixed floors; adding more pro clips makes them fairer.

## Tests

```powershell
python -m unittest test_pose test_scoring
```

`test_scoring` uses `test_data/pro_forehand_pose.json` (pose output for one pro forehand), so it needs no video.

## Phone testing

`localhost` only works from the same PC (and the Flutter web build). An Android emulator reaches this PC at `http://10.0.2.2:5000`. A real phone needs the PC's LAN IP, for example `http://192.168.1.20:5000`, and Python allowed through Windows Firewall.

## Troubleshooting

- `DLL load failed` when importing mediapipe on Windows: install the Microsoft Visual C++ Redistributable (x64).
- `libEGL.so.1` missing on Linux: `sudo apt install libegl1 libgles2`.
- Don't `pip install opencv-python` as well. mediapipe already installs `opencv-contrib-python`, and the two clash.
