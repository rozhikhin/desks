"""Minimal ctypes bindings for Cairo + PangoCairo (PDF and PNG rendering).

Avoids external Python packages (like python3-gi-cairo or weasyprint) by
calling the standard Ubuntu shared libraries ``libcairo.so.2``,
``libpango-1.0.so.0``, ``libpangocairo-1.0.so.0``, and ``libgobject-2.0.so.0``.
"""

from __future__ import annotations

import ctypes
import math
from pathlib import Path

PANGO_SCALE = 1024

PANGO_ALIGN_LEFT = 0
PANGO_ALIGN_CENTER = 1
PANGO_ALIGN_RIGHT = 2

PANGO_WRAP_WORD = 0
PANGO_WRAP_CHAR = 1
PANGO_WRAP_WORD_CHAR = 2

CAIRO_FORMAT_ARGB32 = 0
CAIRO_PDF_METADATA_TITLE = 0
CAIRO_PDF_METADATA_AUTHOR = 1
CAIRO_PDF_METADATA_SUBJECT = 2
CAIRO_PDF_METADATA_KEYWORDS = 3
CAIRO_PDF_METADATA_CREATOR = 4
CAIRO_PDF_OUTLINE_ROOT = 0
CAIRO_PDF_OUTLINE_FLAG_OPEN = 1


class _PangoRectangle(ctypes.Structure):
    _fields_ = [
        ("x", ctypes.c_int),
        ("y", ctypes.c_int),
        ("width", ctypes.c_int),
        ("height", ctypes.c_int),
    ]


_libcairo = ctypes.CDLL("libcairo.so.2")
_libpangocairo = ctypes.CDLL("libpangocairo-1.0.so.0")
_libpango = ctypes.CDLL("libpango-1.0.so.0")
_libgobject = ctypes.CDLL("libgobject-2.0.so.0")

# Cairo surface & context
_libcairo.cairo_pdf_surface_create.argtypes = [
    ctypes.c_char_p,
    ctypes.c_double,
    ctypes.c_double,
]
_libcairo.cairo_pdf_surface_create.restype = ctypes.c_void_p

_libcairo.cairo_pdf_surface_set_metadata.argtypes = [
    ctypes.c_void_p,
    ctypes.c_int,
    ctypes.c_char_p,
]
_libcairo.cairo_pdf_surface_set_metadata.restype = None

_libcairo.cairo_pdf_surface_add_outline.argtypes = [
    ctypes.c_void_p,
    ctypes.c_int,
    ctypes.c_char_p,
    ctypes.c_char_p,
    ctypes.c_int,
]
_libcairo.cairo_pdf_surface_add_outline.restype = ctypes.c_int

_libcairo.cairo_image_surface_create.argtypes = [
    ctypes.c_int,
    ctypes.c_int,
    ctypes.c_int,
]
_libcairo.cairo_image_surface_create.restype = ctypes.c_void_p

_libcairo.cairo_image_surface_create_from_png.argtypes = [ctypes.c_char_p]
_libcairo.cairo_image_surface_create_from_png.restype = ctypes.c_void_p

_libcairo.cairo_image_surface_get_width.argtypes = [ctypes.c_void_p]
_libcairo.cairo_image_surface_get_width.restype = ctypes.c_int

_libcairo.cairo_image_surface_get_height.argtypes = [ctypes.c_void_p]
_libcairo.cairo_image_surface_get_height.restype = ctypes.c_int

_libcairo.cairo_surface_status.argtypes = [ctypes.c_void_p]
_libcairo.cairo_surface_status.restype = ctypes.c_int

_libcairo.cairo_surface_write_to_png.argtypes = [
    ctypes.c_void_p,
    ctypes.c_char_p,
]
_libcairo.cairo_surface_write_to_png.restype = ctypes.c_int

_libcairo.cairo_surface_finish.argtypes = [ctypes.c_void_p]
_libcairo.cairo_surface_destroy.argtypes = [ctypes.c_void_p]

_libcairo.cairo_create.argtypes = [ctypes.c_void_p]
_libcairo.cairo_create.restype = ctypes.c_void_p
_libcairo.cairo_destroy.argtypes = [ctypes.c_void_p]

_libcairo.cairo_save.argtypes = [ctypes.c_void_p]
_libcairo.cairo_restore.argtypes = [ctypes.c_void_p]
_libcairo.cairo_translate.argtypes = [
    ctypes.c_void_p,
    ctypes.c_double,
    ctypes.c_double,
]
_libcairo.cairo_scale.argtypes = [
    ctypes.c_void_p,
    ctypes.c_double,
    ctypes.c_double,
]
_libcairo.cairo_set_source_rgb.argtypes = [
    ctypes.c_void_p,
    ctypes.c_double,
    ctypes.c_double,
    ctypes.c_double,
]
_libcairo.cairo_set_source_rgba.argtypes = [
    ctypes.c_void_p,
    ctypes.c_double,
    ctypes.c_double,
    ctypes.c_double,
    ctypes.c_double,
]
_libcairo.cairo_set_source_surface.argtypes = [
    ctypes.c_void_p,
    ctypes.c_void_p,
    ctypes.c_double,
    ctypes.c_double,
]
_libcairo.cairo_set_line_width.argtypes = [ctypes.c_void_p, ctypes.c_double]
_libcairo.cairo_set_dash.argtypes = [
    ctypes.c_void_p,
    ctypes.POINTER(ctypes.c_double),
    ctypes.c_int,
    ctypes.c_double,
]
_libcairo.cairo_new_sub_path.argtypes = [ctypes.c_void_p]
_libcairo.cairo_close_path.argtypes = [ctypes.c_void_p]
_libcairo.cairo_move_to.argtypes = [
    ctypes.c_void_p,
    ctypes.c_double,
    ctypes.c_double,
]
_libcairo.cairo_line_to.argtypes = [
    ctypes.c_void_p,
    ctypes.c_double,
    ctypes.c_double,
]
_libcairo.cairo_arc.argtypes = [
    ctypes.c_void_p,
    ctypes.c_double,
    ctypes.c_double,
    ctypes.c_double,
    ctypes.c_double,
    ctypes.c_double,
]
_libcairo.cairo_rectangle.argtypes = [
    ctypes.c_void_p,
    ctypes.c_double,
    ctypes.c_double,
    ctypes.c_double,
    ctypes.c_double,
]
_libcairo.cairo_fill.argtypes = [ctypes.c_void_p]
_libcairo.cairo_fill_preserve.argtypes = [ctypes.c_void_p]
_libcairo.cairo_stroke.argtypes = [ctypes.c_void_p]
_libcairo.cairo_clip.argtypes = [ctypes.c_void_p]
_libcairo.cairo_paint.argtypes = [ctypes.c_void_p]
_libcairo.cairo_show_page.argtypes = [ctypes.c_void_p]
_libcairo.cairo_tag_begin.argtypes = [
    ctypes.c_void_p,
    ctypes.c_char_p,
    ctypes.c_char_p,
]
_libcairo.cairo_tag_end.argtypes = [ctypes.c_void_p, ctypes.c_char_p]

# Pango & PangoCairo
_libpangocairo.pango_cairo_create_layout.argtypes = [ctypes.c_void_p]
_libpangocairo.pango_cairo_create_layout.restype = ctypes.c_void_p
_libpangocairo.pango_cairo_show_layout.argtypes = [
    ctypes.c_void_p,
    ctypes.c_void_p,
]
_libpangocairo.pango_cairo_update_layout.argtypes = [
    ctypes.c_void_p,
    ctypes.c_void_p,
]
_libpangocairo.pango_cairo_context_set_resolution.argtypes = [
    ctypes.c_void_p,
    ctypes.c_double,
]
_libpango.pango_layout_get_context.argtypes = [ctypes.c_void_p]
_libpango.pango_layout_get_context.restype = ctypes.c_void_p

_libpango.pango_font_description_from_string.argtypes = [ctypes.c_char_p]
_libpango.pango_font_description_from_string.restype = ctypes.c_void_p
_libpango.pango_font_description_free.argtypes = [ctypes.c_void_p]

_libpango.pango_layout_set_font_description.argtypes = [
    ctypes.c_void_p,
    ctypes.c_void_p,
]
_libpango.pango_layout_set_width.argtypes = [ctypes.c_void_p, ctypes.c_int]
_libpango.pango_layout_set_wrap.argtypes = [ctypes.c_void_p, ctypes.c_int]
_libpango.pango_layout_set_alignment.argtypes = [ctypes.c_void_p, ctypes.c_int]
_libpango.pango_layout_set_spacing.argtypes = [ctypes.c_void_p, ctypes.c_int]
_libpango.pango_layout_set_text.argtypes = [
    ctypes.c_void_p,
    ctypes.c_char_p,
    ctypes.c_int,
]
_libpango.pango_layout_set_markup.argtypes = [
    ctypes.c_void_p,
    ctypes.c_char_p,
    ctypes.c_int,
]
_libpango.pango_layout_get_extents.argtypes = [
    ctypes.c_void_p,
    ctypes.POINTER(_PangoRectangle),
    ctypes.POINTER(_PangoRectangle),
]

_libgobject.g_object_unref.argtypes = [ctypes.c_void_p]


def hex_rgb(value: str) -> tuple[float, float, float]:
    cleaned = value.lstrip("#")
    return (
        int(cleaned[0:2], 16) / 255.0,
        int(cleaned[2:4], 16) / 255.0,
        int(cleaned[4:6], 16) / 255.0,
    )


class Canvas:
    """High-level wrapper over a Cairo PDF or PNG surface + Pango layout."""

    def __init__(self, surface: int, *, is_pdf: bool = False) -> None:
        if not surface:
            raise RuntimeError("Failed to create Cairo surface")
        self.surface = surface
        self.is_pdf = is_pdf
        self.cr = _libcairo.cairo_create(surface)

    @classmethod
    def pdf(cls, path: Path, width: float, height: float) -> "Canvas":
        path.parent.mkdir(parents=True, exist_ok=True)
        surf = _libcairo.cairo_pdf_surface_create(
            str(path).encode("utf-8"), width, height
        )
        return cls(surf, is_pdf=True)

    @classmethod
    def png(cls, width: int, height: int, scale: float = 1.0) -> "Canvas":
        surf = _libcairo.cairo_image_surface_create(
            CAIRO_FORMAT_ARGB32, int(width * scale), int(height * scale)
        )
        canvas = cls(surf, is_pdf=False)
        if scale != 1.0:
            _libcairo.cairo_scale(canvas.cr, scale, scale)
        return canvas

    def set_pdf_metadata(self, field: int, value: str) -> None:
        if self.is_pdf:
            _libcairo.cairo_pdf_surface_set_metadata(
                self.surface, field, value.encode("utf-8")
            )

    def add_outline(
        self,
        parent_id: int,
        title: str,
        dest: str,
        flags: int = CAIRO_PDF_OUTLINE_FLAG_OPEN,
    ) -> int:
        if not self.is_pdf:
            return 0
        return int(
            _libcairo.cairo_pdf_surface_add_outline(
                self.surface,
                parent_id,
                title.encode("utf-8"),
                dest.encode("utf-8"),
                flags,
            )
        )

    def tag_begin(self, name: str, attributes: str = "") -> None:
        if self.is_pdf:
            _libcairo.cairo_tag_begin(
                self.cr, name.encode("utf-8"), attributes.encode("utf-8")
            )

    def tag_end(self, name: str) -> None:
        if self.is_pdf:
            _libcairo.cairo_tag_end(self.cr, name.encode("utf-8"))

    def save(self) -> None:
        _libcairo.cairo_save(self.cr)

    def restore(self) -> None:
        _libcairo.cairo_restore(self.cr)

    def set_rgb(self, color: str) -> None:
        r, g, b = hex_rgb(color)
        _libcairo.cairo_set_source_rgb(self.cr, r, g, b)

    def set_rgba(self, color: str, alpha: float) -> None:
        r, g, b = hex_rgb(color)
        _libcairo.cairo_set_source_rgba(self.cr, r, g, b, alpha)

    def set_line_width(self, width: float) -> None:
        _libcairo.cairo_set_line_width(self.cr, width)

    def set_dash(self, dashes: list[float]) -> None:
        if not dashes:
            _libcairo.cairo_set_dash(self.cr, None, 0, 0.0)
        else:
            arr = (ctypes.c_double * len(dashes))(*dashes)
            _libcairo.cairo_set_dash(self.cr, arr, len(dashes), 0.0)

    def rect(
        self,
        x: float,
        y: float,
        w: float,
        h: float,
        *,
        fill: str | None = None,
        fill_alpha: float = 1.0,
        stroke: str | None = None,
        line_width: float = 1.0,
        radius: float = 0.0,
    ) -> None:
        self.save()
        if radius > 0:
            r = min(radius, w / 2.0, h / 2.0)
            _libcairo.cairo_new_sub_path(self.cr)
            _libcairo.cairo_arc(
                self.cr, x + w - r, y + r, r, -math.pi / 2.0, 0.0
            )
            _libcairo.cairo_arc(
                self.cr, x + w - r, y + h - r, r, 0.0, math.pi / 2.0
            )
            _libcairo.cairo_arc(
                self.cr, x + r, y + h - r, r, math.pi / 2.0, math.pi
            )
            _libcairo.cairo_arc(
                self.cr, x + r, y + r, r, math.pi, 3.0 * math.pi / 2.0
            )
            _libcairo.cairo_close_path(self.cr)
        else:
            _libcairo.cairo_rectangle(self.cr, x, y, w, h)

        if fill is not None:
            if fill_alpha < 1.0:
                self.set_rgba(fill, fill_alpha)
            else:
                self.set_rgb(fill)
            if stroke is not None:
                _libcairo.cairo_fill_preserve(self.cr)
            else:
                _libcairo.cairo_fill(self.cr)

        if stroke is not None:
            self.set_rgb(stroke)
            self.set_line_width(line_width)
            _libcairo.cairo_stroke(self.cr)
        self.restore()

    def line(
        self,
        x1: float,
        y1: float,
        x2: float,
        y2: float,
        *,
        color: str = "#CBD5E1",
        width: float = 1.0,
        dashed: bool = False,
    ) -> None:
        self.save()
        self.set_rgb(color)
        self.set_line_width(width)
        if dashed:
            self.set_dash([5.0, 4.0])
        _libcairo.cairo_move_to(self.cr, x1, y1)
        _libcairo.cairo_line_to(self.cr, x2, y2)
        _libcairo.cairo_stroke(self.cr)
        self.restore()

    def arrow(
        self,
        x1: float,
        y1: float,
        x2: float,
        y2: float,
        *,
        color: str = "#475569",
        width: float = 2.0,
        dashed: bool = False,
    ) -> None:
        self.line(x1, y1, x2, y2, color=color, width=width, dashed=dashed)
        angle = math.atan2(y2 - y1, x2 - x1)
        head = 9.0
        self.save()
        self.set_rgb(color)
        _libcairo.cairo_move_to(self.cr, x2, y2)
        _libcairo.cairo_line_to(
            self.cr,
            x2 - head * math.cos(angle - math.pi / 6.0),
            y2 - head * math.sin(angle - math.pi / 6.0),
        )
        _libcairo.cairo_line_to(
            self.cr,
            x2 - head * math.cos(angle + math.pi / 6.0),
            y2 - head * math.sin(angle + math.pi / 6.0),
        )
        _libcairo.cairo_close_path(self.cr)
        _libcairo.cairo_fill(self.cr)
        self.restore()

    def _make_layout(
        self,
        text: str,
        *,
        width: float | None,
        font: str,
        align: int,
        spacing: float,
        markup: bool,
    ) -> int:
        layout = _libpangocairo.pango_cairo_create_layout(self.cr)
        if self.is_pdf:
            pctx = _libpango.pango_layout_get_context(layout)
            _libpangocairo.pango_cairo_context_set_resolution(pctx, 72.0)
            _libpangocairo.pango_cairo_update_layout(self.cr, layout)
        fd = _libpango.pango_font_description_from_string(font.encode("utf-8"))
        _libpango.pango_layout_set_font_description(layout, fd)
        _libpango.pango_font_description_free(fd)
        if width is not None:
            _libpango.pango_layout_set_width(layout, int(width * PANGO_SCALE))
        _libpango.pango_layout_set_wrap(layout, PANGO_WRAP_WORD_CHAR)
        _libpango.pango_layout_set_alignment(layout, align)
        if spacing > 0:
            _libpango.pango_layout_set_spacing(
                layout, int(spacing * PANGO_SCALE)
            )
        encoded = text.encode("utf-8")
        if markup:
            _libpango.pango_layout_set_markup(layout, encoded, len(encoded))
        else:
            _libpango.pango_layout_set_text(layout, encoded, len(encoded))
        return int(layout)

    def measure_text(
        self,
        text: str,
        *,
        width: float | None = None,
        font: str = "Noto Sans 10",
        align: int = PANGO_ALIGN_LEFT,
        spacing: float = 2.5,
        markup: bool = False,
    ) -> tuple[float, float]:
        layout = self._make_layout(
            text,
            width=width,
            font=font,
            align=align,
            spacing=spacing,
            markup=markup,
        )
        logical = _PangoRectangle()
        _libpango.pango_layout_get_extents(layout, None, ctypes.byref(logical))
        _libgobject.g_object_unref(layout)
        return (logical.width / PANGO_SCALE, logical.height / PANGO_SCALE)

    def draw_text(
        self,
        x: float,
        y: float,
        text: str,
        *,
        width: float | None = None,
        font: str = "Noto Sans 10",
        color: str = "#1E293B",
        align: int = PANGO_ALIGN_LEFT,
        spacing: float = 2.5,
        markup: bool = False,
    ) -> float:
        layout = self._make_layout(
            text,
            width=width,
            font=font,
            align=align,
            spacing=spacing,
            markup=markup,
        )
        logical = _PangoRectangle()
        _libpango.pango_layout_get_extents(layout, None, ctypes.byref(logical))
        self.save()
        self.set_rgb(color)
        _libcairo.cairo_move_to(self.cr, x, y)
        _libpangocairo.pango_cairo_show_layout(self.cr, layout)
        self.restore()
        _libgobject.g_object_unref(layout)
        return logical.height / PANGO_SCALE

    def draw_png(
        self,
        path: Path,
        x: float,
        y: float,
        w: float,
        h: float,
        *,
        radius: float = 0.0,
    ) -> None:
        img = _libcairo.cairo_image_surface_create_from_png(
            str(path).encode("utf-8")
        )
        if _libcairo.cairo_surface_status(img) != 0:
            _libcairo.cairo_surface_destroy(img)
            raise RuntimeError(f"Failed to load PNG: {path}")
        iw = _libcairo.cairo_image_surface_get_width(img)
        ih = _libcairo.cairo_image_surface_get_height(img)
        self.save()
        if radius > 0:
            r = min(radius, w / 2.0, h / 2.0)
            _libcairo.cairo_new_sub_path(self.cr)
            _libcairo.cairo_arc(
                self.cr, x + w - r, y + r, r, -math.pi / 2.0, 0.0
            )
            _libcairo.cairo_arc(
                self.cr, x + w - r, y + h - r, r, 0.0, math.pi / 2.0
            )
            _libcairo.cairo_arc(
                self.cr, x + r, y + h - r, r, math.pi / 2.0, math.pi
            )
            _libcairo.cairo_arc(
                self.cr, x + r, y + r, r, math.pi, 3.0 * math.pi / 2.0
            )
            _libcairo.cairo_close_path(self.cr)
            _libcairo.cairo_clip(self.cr)
        _libcairo.cairo_translate(self.cr, x, y)
        _libcairo.cairo_scale(self.cr, w / iw, h / ih)
        _libcairo.cairo_set_source_surface(self.cr, img, 0.0, 0.0)
        _libcairo.cairo_paint(self.cr)
        self.restore()
        _libcairo.cairo_surface_destroy(img)

    def show_page(self) -> None:
        _libcairo.cairo_show_page(self.cr)

    def write_png(self, path: Path) -> None:
        path.parent.mkdir(parents=True, exist_ok=True)
        status = _libcairo.cairo_surface_write_to_png(
            self.surface, str(path).encode("utf-8")
        )
        if status != 0:
            raise RuntimeError(f"Failed to write PNG {path}: status={status}")

    def close(self) -> None:
        if self.cr:
            _libcairo.cairo_destroy(self.cr)
            self.cr = 0
        if self.surface:
            _libcairo.cairo_surface_finish(self.surface)
            _libcairo.cairo_surface_destroy(self.surface)
            self.surface = 0
