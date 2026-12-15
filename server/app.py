"""RallyLoop local analysis server.

Run:  python app.py   (listens on http://0.0.0.0:5000)
"""
from __future__ import annotations

import os
import tempfile

from flask import Flask, jsonify, request
from flask_cors import CORS

from pose import MODEL_PATH, analyze_video
from scoring import score_clip

# Matches the stroke ids in app/lib/data/mock_data.dart.
STROKES = {"fh", "bh", "serve", "return"}

app = Flask(__name__)
app.config["MAX_CONTENT_LENGTH"] = 200 * 1024 * 1024  # 200 MB upload cap
CORS(app)  # lets the Flutter web build call this server


@app.get("/health")
def health():
    return jsonify(status="ok", modelLoaded=MODEL_PATH.exists())


@app.post("/analyze")
def analyze():
    video = request.files.get("video")
    stroke = (request.form.get("stroke") or "").lower()
    hand = (request.form.get("hand") or "right").lower()
    if video is None or not video.filename:
        return jsonify(error="Send the clip as multipart form field 'video'"), 400
    if stroke not in STROKES:
        return jsonify(error=f"'stroke' must be one of {sorted(STROKES)}"), 400
    if hand not in {"right", "left", "auto"}:
        return jsonify(error="'hand' must be right, left or auto"), 400

    suffix = os.path.splitext(video.filename)[1] or ".mp4"
    fd, path = tempfile.mkstemp(suffix=suffix)
    os.close(fd)
    try:
        video.save(path)
        result = analyze_video(path)
    except FileNotFoundError as e:
        return jsonify(error=str(e)), 500
    except ValueError as e:
        return jsonify(error=str(e)), 400
    except Exception as e:  # keep errors as JSON so the app can show them
        app.logger.exception("analyze failed")
        return jsonify(error=f"Analysis failed: {e}"), 500
    finally:
        os.remove(path)

    result["stroke"] = stroke
    try:
        scoring = score_clip(
            result["frames"], result["video"]["width"], result["video"]["height"], stroke, hand
        )
    except Exception as e:  # the skeleton is still useful without a score
        app.logger.exception("scoring failed")
        scoring = {"available": False, "reason": f"Scoring failed: {e}", "swings": []}
    result["scoring"] = scoring
    result["matchPercent"] = scoring.get("matchPercent")
    return jsonify(result)


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=int(os.environ.get("PORT", 5000)), debug=True)
