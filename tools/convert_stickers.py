#!/usr/bin/env python3
"""Convert uploaded premium sticker GIFs into compact grid sprite sheets."""
from pathlib import Path
from PIL import Image, ImageSequence
import json

SOURCE = Path("assets/stickers/animated_source")
OUTPUT = Path("assets/stickers/animated")
SIZE = 256
COLUMNS = 8
MAX_FRAMES = 48
TARGET_FPS = 12

OUTPUT.mkdir(parents=True, exist_ok=True)
converted = 0
for gif_path in sorted(SOURCE.glob("*.gif")):
    try:
        with Image.open(gif_path) as gif:
            frames = []
            duration_total = 0
            for frame in ImageSequence.Iterator(gif):
                rgba = frame.convert("RGBA")
                rgba.thumbnail((SIZE, SIZE), Image.Resampling.LANCZOS)
                canvas = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
                canvas.alpha_composite(rgba, ((SIZE-rgba.width)//2, (SIZE-rgba.height)//2))
                frames.append(canvas)
                duration_total += int(frame.info.get("duration", 80))
                if len(frames) >= MAX_FRAMES:
                    break
            if not frames:
                continue
            columns = min(COLUMNS, len(frames))
            rows = (len(frames) + columns - 1) // columns
            sheet = Image.new("RGBA", (columns*SIZE, rows*SIZE), (0,0,0,0))
            for i, frame in enumerate(frames):
                sheet.alpha_composite(frame, ((i % columns)*SIZE, (i // columns)*SIZE))
            key = gif_path.stem
            sheet.save(OUTPUT / f"{key}.png", optimize=True)
            fps = min(TARGET_FPS, max(6, round(len(frames) / max(duration_total/1000, 0.1))))
            (OUTPUT / f"{key}.json").write_text(json.dumps({
                "frame_width": SIZE, "frame_height": SIZE, "columns": columns,
                "rows": rows, "frame_count": len(frames), "fps": fps
            }, ensure_ascii=False, indent=2) + "\n")
            converted += 1
    except Exception as exc:
        print(f"FAILED {gif_path.name}: {exc}")
        raise
print(f"Converted {converted} GIF files.")
if converted != 50:
    raise SystemExit(f"Expected 50 GIFs, found/converted {converted}.")
