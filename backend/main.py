"""Reference FastAPI backend for FaceSwap Studio.

Default mode runs in DEMO_MODE=true when InsightFace is not installed, allowing
you to test the complete Android client workflow (upload, progress tracking,
before/after preview, gallery saving, sharing) immediately.

To run locally:
    pip install -r requirements.txt
    uvicorn main:app --host 0.0.0.0 --port 8000
"""

from __future__ import annotations

import io
import os
from pathlib import Path
from typing import Literal

from fastapi import FastAPI, File, Form, UploadFile
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse, Response
from PIL import Image, ImageDraw, ImageFont, ImageOps

APP_VERSION = "1.0.0"
DEMO_MODE = os.getenv("DEMO_MODE", "true").lower() not in {"0", "false", "no"}
IMAGE_EXTS = {".jpg", ".jpeg", ".png", ".webp"}
VIDEO_EXTS = {".mp4", ".mov", ".m4v", ".webm"}
MAX_IMAGE_BYTES = 25 * 1024 * 1024
MAX_VIDEO_BYTES = 150 * 1024 * 1024

app = FastAPI(
    title="FaceSwap Studio API",
    version=APP_VERSION,
    description="Open-source FastAPI reference backend for FaceSwap Studio Android App.",
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=False,
    allow_methods=["*"],
    allow_headers=["*"],
)


def _error(status_code: int, error_code: str, detail: str) -> JSONResponse:
    return JSONResponse(
        status_code=status_code,
        content={"error_code": error_code, "detail": detail},
    )


def _run_demo_image_composite(
    source_bytes: bytes,
    target_bytes: bytes,
    enhance_face: bool,
) -> bytes:
    """Builds a clean preview image proving end-to-end App upload/download works."""
    target = ImageOps.exif_transpose(Image.open(io.BytesIO(target_bytes))).convert("RGBA")
    source = ImageOps.exif_transpose(Image.open(io.BytesIO(source_bytes))).convert("RGBA")

    # Place a subtle circular source-face badge in the top-left corner and a translucent watermark.
    badge_size = max(72, min(target.width, target.height) // 5)
    thumb = ImageOps.fit(source, (badge_size, badge_size), method=Image.Resampling.LANCZOS)

    mask = Image.new("L", (badge_size, badge_size), 0)
    mask_draw = ImageDraw.Draw(mask)
    mask_draw.ellipse((0, 0, badge_size - 1, badge_size - 1), fill=255)

    margin = max(16, badge_size // 5)
    ring_pad = 4
    overlay = Image.new("RGBA", target.size, (0, 0, 0, 0))
    draw = ImageDraw.Draw(overlay)
    draw.ellipse(
        (
            margin - ring_pad,
            margin - ring_pad,
            margin + badge_size + ring_pad,
            margin + badge_size + ring_pad,
        ),
        fill=(0, 229, 255, 220),
    )
    overlay.paste(thumb, (margin, margin), mask)

    tag_text = f"DEMO PREVIEW  |  HD Restore: {'ON' if enhance_face else 'OFF'}"
    bar_h = max(36, target.height // 18)
    draw.rectangle((0, target.height - bar_h, target.width, target.height), fill=(9, 12, 18, 200))
    font = ImageFont.load_default()
    draw.text(
        (16, target.height - bar_h + max(8, (bar_h - 14) // 2)),
        tag_text,
        fill=(0, 229, 255, 255),
        font=font,
    )

    combined = Image.alpha_composite(target, overlay).convert("RGB")
    out = io.BytesIO()
    combined.save(out, format="PNG")
    return out.getvalue()


def _run_real_faceswap_pipeline(
    source_bytes: bytes,
    target_bytes: bytes,
    mode: Literal["image", "video"],
    enhance_face: bool,
) -> tuple[bytes, str]:
    """Integration point for real InsightFace (inswapper_128) + GFPGAN inference.

    Install optional packages in requirements.txt and place model weights in
    `~/.insightface/models/` (or your custom `MODELS_DIR`), then implement:
      1. Decode source_bytes via cv2.imdecode -> run FaceAnalysis.get()
         If len(source_faces) == 0 -> raise ValueError("NO_FACE_DETECTED_SOURCE")
      2. For image mode: decode target_bytes -> FaceAnalysis.get()
         If len(target_faces) == 0 -> raise ValueError("NO_FACE_DETECTED_TARGET")
         Run inswapper.get(target_img, target_face, source_face, paste_back=True)
         If enhance_face: pass through GFPGANer.enhance(...)
      3. For video mode: process frames with cv2.VideoCapture / VideoWriter + ffmpeg
         audio muxing, then return MP4 bytes.
    """
    raise RuntimeError(
        "Real inference mode (DEMO_MODE=false) requires InsightFace & GFPGAN "
        "to be wired in `_run_real_faceswap_pipeline`."
    )


@app.get("/health")
async def health() -> dict[str, object]:
    return {
        "status": "ok",
        "version": APP_VERSION,
        "demo_mode": DEMO_MODE,
        "engine": "demo_composite" if DEMO_MODE else "insightface_inswapper",
    }


@app.post("/api/v1/swap")
async def swap_face(
    source_image: UploadFile = File(...),
    target_media: UploadFile = File(...),
    mode: Literal["image", "video"] = Form("image"),
    enhance_face: bool = Form(True),
) -> Response:
    source_ext = Path(source_image.filename or "").suffix.lower()
    target_ext = Path(target_media.filename or "").suffix.lower()

    if source_ext and source_ext not in IMAGE_EXTS:
        return _error(
            415,
            "UNSUPPORTED_FORMAT",
            f"不支持的源人脸图片格式：{source_ext}（支持 JPG/PNG/WebP）",
        )

    allowed_target_exts = VIDEO_EXTS if mode == "video" else IMAGE_EXTS
    if target_ext and target_ext not in allowed_target_exts:
        return _error(
            415,
            "UNSUPPORTED_FORMAT",
            f"不支持的目标文件格式：{target_ext}",
        )

    source_bytes = await source_image.read()
    target_bytes = await target_media.read()

    if len(source_bytes) > MAX_IMAGE_BYTES:
        return _error(413, "FILE_TOO_LARGE", "源人脸图片超过 25 MB 限制")

    max_target = MAX_VIDEO_BYTES if mode == "video" else MAX_IMAGE_BYTES
    if len(target_bytes) > max_target:
        return _error(413, "FILE_TOO_LARGE", "目标素材文件过大")

    if not source_bytes or not target_bytes:
        return _error(400, "EMPTY_FILE", "上传的文件内容为空")

    if DEMO_MODE:
        if mode == "video":
            return Response(
                content=target_bytes,
                media_type="video/mp4",
                headers={"X-FaceSwap-Demo": "true"},
            )
        try:
            output_png = _run_demo_image_composite(
                source_bytes=source_bytes,
                target_bytes=target_bytes,
                enhance_face=enhance_face,
            )
        except Exception as exc:
            return _error(400, "UNSUPPORTED_FORMAT", f"图片解析失败：{exc}")
        return Response(
            content=output_png,
            media_type="image/png",
            headers={"X-FaceSwap-Demo": "true"},
        )

    try:
        output_bytes, media_type = _run_real_faceswap_pipeline(
            source_bytes=source_bytes,
            target_bytes=target_bytes,
            mode=mode,
            enhance_face=enhance_face,
        )
        return Response(content=output_bytes, media_type=media_type)
    except ValueError as exc:
        code = str(exc)
        if code in {"NO_FACE_DETECTED_SOURCE", "NO_FACE_DETECTED_TARGET"}:
            msg = "源人脸照片未检测到人脸" if "SOURCE" in code else "目标素材未检测到人脸"
            return _error(422, code, msg)
        return _error(400, "INVALID_INPUT", code)
    except Exception as exc:
        return _error(500, "SERVER_ERROR", str(exc))
