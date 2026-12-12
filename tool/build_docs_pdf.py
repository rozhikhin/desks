#!/usr/bin/env python3
"""Convert Desks Markdown documentation to publication-grade PDF files.

Automatically discovers all platform guides under:
  - docs/user/<platform>/*.md
  - docs/developer/<platform>/*.md

Uses Cairo + PangoCairo (via tool/cairo_pango.py) and Pillow — standard Ubuntu
Desktop components with full Cyrillic support, PDF bookmarks (outline),
clickable Table of Contents, framed screenshots, tables, code blocks, and
callout boxes.
"""

from __future__ import annotations

import argparse
import html
import re
import sys
from dataclasses import dataclass, field
from pathlib import Path
from typing import Any

from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
from cairo_pango import (  # noqa: E402
    CAIRO_PDF_METADATA_AUTHOR,
    CAIRO_PDF_METADATA_CREATOR,
    CAIRO_PDF_METADATA_SUBJECT,
    CAIRO_PDF_METADATA_TITLE,
    CAIRO_PDF_OUTLINE_FLAG_OPEN,
    CAIRO_PDF_OUTLINE_ROOT,
    PANGO_ALIGN_CENTER,
    PANGO_ALIGN_LEFT,
    PANGO_ALIGN_RIGHT,
    Canvas,
)

REPO_ROOT = Path(__file__).resolve().parent.parent
APP_ICON_PATH = REPO_ROOT / "linux" / "packaging" / "icons" / "ru.itwk.desks.png"

PAGE_W = 595.28  # A4 width in pt
PAGE_H = 841.89  # A4 height in pt
MARGIN_L = 48.0
MARGIN_R = 48.0
MARGIN_T = 56.0
MARGIN_B = 54.0
CONTENT_W = PAGE_W - MARGIN_L - MARGIN_R

PLATFORM_LABELS = {
    "linux-deb": "Linux — .deb (Ubuntu 22.04 / 24.04 LTS, x64)",
    "web-symfony": "Web (PHP Symfony)",
    "windows": "Windows",
    "macos": "macOS",
}


# ---------------------------------------------------------------------------
# Markdown AST & Parser
# ---------------------------------------------------------------------------


@dataclass
class HeadingBlock:
    level: int
    text: str


@dataclass
class ParagraphBlock:
    text: str


@dataclass
class ListItem:
    level: int
    ordered: bool
    marker: str
    text: str


@dataclass
class ListBlock:
    items: list[ListItem]


@dataclass
class CodeBlock:
    lang: str
    code: str


@dataclass
class TableBlock:
    headers: list[str]
    rows: list[list[str]]


@dataclass
class QuoteBlock:
    text: str


@dataclass
class ImageBlock:
    alt: str
    src: str


@dataclass
class RuleBlock:
    pass


Block = (
    HeadingBlock
    | ParagraphBlock
    | ListBlock
    | CodeBlock
    | TableBlock
    | QuoteBlock
    | ImageBlock
    | RuleBlock
)


def _split_table_row(line: str) -> list[str]:
    stripped = line.strip()
    if stripped.startswith("|"):
        stripped = stripped[1:]
    if stripped.endswith("|"):
        stripped = stripped[:-1]
    return [cell.strip() for cell in stripped.split("|")]


def _is_table_separator(line: str) -> bool:
    stripped = line.strip()
    if "|" not in stripped:
        return False
    cells = _split_table_row(stripped)
    if not cells:
        return False
    return all(bool(re.fullmatch(r":?-{3,}:?", c)) for c in cells)


def parse_markdown(source: str) -> list[Block]:
    lines = source.replace("\r\n", "\n").split("\n")
    blocks: list[Block] = []
    i = 0
    n = len(lines)

    while i < n:
        line = lines[i]
        stripped = line.strip()

        if not stripped:
            i += 1
            continue

        # Horizontal rule
        if re.fullmatch(r"(-{3,}|\*{3,}|_{3,})", stripped):
            blocks.append(RuleBlock())
            i += 1
            continue

        # Fenced code block
        fence = re.match(r"^```(\S*)\s*$", stripped)
        if fence:
            lang = fence.group(1)
            code_lines: list[str] = []
            i += 1
            while i < n and not lines[i].strip().startswith("```"):
                code_lines.append(lines[i])
                i += 1
            if i < n:
                i += 1
            blocks.append(CodeBlock(lang=lang, code="\n".join(code_lines)))
            continue

        # Heading
        heading = re.match(r"^(#{1,4})\s+(.*)$", stripped)
        if heading:
            blocks.append(
                HeadingBlock(
                    level=len(heading.group(1)),
                    text=heading.group(2).strip(),
                )
            )
            i += 1
            continue

        # Standalone image
        img = re.fullmatch(r"!\[([^\]]*)\]\(([^)]+)\)", stripped)
        if img:
            blocks.append(ImageBlock(alt=img.group(1).strip(), src=img.group(2).strip()))
            i += 1
            continue

        # Table
        if (
            "|" in stripped
            and i + 1 < n
            and _is_table_separator(lines[i + 1])
        ):
            headers = _split_table_row(lines[i])
            i += 2
            rows: list[list[str]] = []
            while i < n and lines[i].strip() and "|" in lines[i]:
                row = _split_table_row(lines[i])
                while len(row) < len(headers):
                    row.append("")
                rows.append(row[: len(headers)])
                i += 1
            blocks.append(TableBlock(headers=headers, rows=rows))
            continue

        # Blockquote
        if stripped.startswith(">"):
            q_lines: list[str] = []
            while i < n and lines[i].strip().startswith(">"):
                q_lines.append(re.sub(r"^>\s?", "", lines[i].strip()))
                i += 1
            blocks.append(QuoteBlock(text=" ".join(l for l in q_lines if l)))
            continue

        # List
        list_match = re.match(r"^(\s*)([-*]|\d+\.)\s+(.*)$", line)
        if list_match:
            items: list[ListItem] = []
            while i < n:
                cur = lines[i]
                if not cur.strip():
                    # Allow blank line between list items only if next line continues list
                    if i + 1 < n and re.match(r"^(\s*)([-*]|\d+\.)\s+", lines[i + 1]):
                        i += 1
                        continue
                    break
                m = re.match(r"^(\s*)([-*]|\d+\.)\s+(.*)$", cur)
                if m:
                    indent = len(m.group(1).replace("\t", "  "))
                    level = min(indent // 2, 2)
                    marker = m.group(2)
                    ordered = marker.endswith(".")
                    items.append(
                        ListItem(
                            level=level,
                            ordered=ordered,
                            marker=marker,
                            text=m.group(3).strip(),
                        )
                    )
                    i += 1
                elif cur.startswith("  ") and items:
                    # Continuation line of previous list item (skip indented code fences)
                    if cur.strip().startswith("```"):
                        break
                    items[-1].text += " " + cur.strip()
                    i += 1
                else:
                    break
            blocks.append(ListBlock(items=items))
            continue

        # Paragraph
        p_lines: list[str] = []
        while i < n:
            cur = lines[i]
            s = cur.strip()
            if (
                not s
                or re.fullmatch(r"(-{3,}|\*{3,}|_{3,})", s)
                or s.startswith("```")
                or re.match(r"^#{1,4}\s+", s)
                or re.fullmatch(r"!\[([^\]]*)\]\(([^)]+)\)", s)
                or s.startswith(">")
                or re.match(r"^(\s*)([-*]|\d+\.)\s+", cur)
                or ("|" in s and i + 1 < n and _is_table_separator(lines[i + 1]))
            ):
                break
            p_lines.append(cur)
            i += 1
        # Preserve intentional Markdown hard breaks (two trailing spaces)
        joined = ""
        for idx, pl in enumerate(p_lines):
            if idx == 0:
                joined = pl.rstrip()
            elif p_lines[idx - 1].endswith("  "):
                joined += "\n" + pl.strip()
            else:
                joined += " " + pl.strip()
        blocks.append(ParagraphBlock(text=joined))

    return blocks


# ---------------------------------------------------------------------------
# Inline Markdown -> Pango Markup Converter
# ---------------------------------------------------------------------------


def inline_to_pango(text: str) -> str:
    """Convert inline Markdown (`code`, **bold**, *italic*, [links](url)) to Pango markup."""
    # Extract inline code spans first so their contents are never formatted
    tokens: list[str] = []

    def _stash_code(match: re.Match[str]) -> str:
        code = html.escape(match.group(1), quote=False)
        rendered = (
            '<span font_family="Noto Sans Mono" size="90%" '
            'foreground="#0F172A" background="#E2E8F0">'
            f"{code}</span>"
        )
        idx = len(tokens)
        tokens.append(rendered)
        return f"\x00CODE{idx}\x00"

    protected = re.sub(r"`([^`]+)`", _stash_code, text)

    # Extract Markdown links [label](target)
    def _stash_link(match: re.Match[str]) -> str:
        label = inline_to_pango(match.group(1))
        rendered = f'<span foreground="#1D4ED8"><u>{label}</u></span>'
        idx = len(tokens)
        tokens.append(rendered)
        return f"\x00CODE{idx}\x00"

    protected = re.sub(r"\[([^\]]+)\]\(([^)]+)\)", _stash_link, protected)

    # Escape XML special characters
    escaped = html.escape(protected, quote=False)

    # Bold + italic
    escaped = re.sub(r"\*\*\*(.+?)\*\*\*", r"<b><i>\1</i></b>", escaped)
    # Bold
    escaped = re.sub(r"\*\*(.+?)\*\*", r"<b>\1</b>", escaped)
    # Italic (*text*, avoiding stray asterisks)
    escaped = re.sub(r"(?<!\*)\*(?!\s)(.+?)(?<!\s)\*(?!\*)", r"<i>\1</i>", escaped)

    # Restore stashed spans
    for idx, rendered in enumerate(tokens):
        escaped = escaped.replace(f"\x00CODE{idx}\x00", rendered)

    return escaped


def strip_markdown(text: str) -> str:
    text = re.sub(r"`([^`]+)`", r"\1", text)
    text = re.sub(r"\[([^\]]+)\]\(([^)]+)\)", r"\1", text)
    text = re.sub(r"\*\*([^*]+)\*\*", r"\1", text)
    text = re.sub(r"\*([^*]+)\*", r"\1", text)
    return text.strip()


# ---------------------------------------------------------------------------
# PDF Renderer (Two-pass: Pass 1 measures TOC/pages, Pass 2 writes final PDF)
# ---------------------------------------------------------------------------


@dataclass
class TocEntry:
    level: int
    title: str
    page: int
    y: float


@dataclass
class DocMeta:
    title: str
    audience: str
    platform_slug: str
    platform_label: str
    meta_lines: list[str] = field(default_factory=list)


class PdfDocRenderer:
    def __init__(
        self,
        *,
        md_path: Path,
        pdf_path: Path,
        audience: str,
        platform_slug: str,
    ) -> None:
        self.md_path = md_path
        self.pdf_path = pdf_path
        self.base_dir = md_path.parent
        self.audience = audience
        self.platform_slug = platform_slug
        self.platform_label = PLATFORM_LABELS.get(platform_slug, platform_slug)

        source = md_path.read_text(encoding="utf-8")
        raw_blocks = parse_markdown(source)
        self.meta, self.blocks = self._extract_front_matter(raw_blocks)

        self.canvas: Canvas
        self.page_num = 1
        self.total_pages = 1
        self.y = MARGIN_T
        self.fig_num = 0
        self.toc_recorded: list[TocEntry] = []
        self.toc_reference: list[TocEntry] = []
        self.dry_run = True

    def _extract_front_matter(
        self, blocks: list[Block]
    ) -> tuple[DocMeta, list[Block]]:
        title = self.md_path.stem
        meta_lines: list[str] = []
        idx = 0

        if idx < len(blocks) and isinstance(blocks[idx], HeadingBlock) and blocks[idx].level == 1:
            title = strip_markdown(blocks[idx].text)
            idx += 1

        if idx < len(blocks) and isinstance(blocks[idx], ParagraphBlock):
            candidate_lines = [
                line.strip()
                for line in blocks[idx].text.split("\n")
                if line.strip()
            ]
            if candidate_lines and all(l.startswith("**") for l in candidate_lines):
                meta_lines = candidate_lines
                idx += 1

        if idx < len(blocks) and isinstance(blocks[idx], RuleBlock):
            idx += 1

        return (
            DocMeta(
                title=title,
                audience=self.audience,
                platform_slug=self.platform_slug,
                platform_label=self.platform_label,
                meta_lines=meta_lines,
            ),
            blocks[idx:],
        )

    def render(self) -> int:
        # Pass 1: measure layout and collect exact heading page numbers + total pages
        scratch_pdf = self.pdf_path.with_suffix(".tmp.pdf")
        try:
            self.dry_run = True
            self.toc_reference = []
            self._run_pass(scratch_pdf)
            first_toc = list(self.toc_recorded)
            first_total = self.total_pages

            # Pass 1b (stabilize TOC height if TOC entries themselves changed page count)
            self.toc_reference = first_toc
            self.total_pages = first_total
            self._run_pass(scratch_pdf)
            stable_toc = list(self.toc_recorded)
            stable_total = self.total_pages

            # Pass 2: final render with accurate TOC page numbers, links, and outlines
            self.dry_run = False
            self.toc_reference = stable_toc
            self.total_pages = stable_total
            self._run_pass(self.pdf_path)
            return self.total_pages
        finally:
            if scratch_pdf.exists():
                scratch_pdf.unlink()

    def _run_pass(self, out_path: Path) -> None:
        self.canvas = Canvas.pdf(out_path, PAGE_W, PAGE_H)
        self.canvas.set_pdf_metadata(CAIRO_PDF_METADATA_TITLE, self.meta.title)
        self.canvas.set_pdf_metadata(CAIRO_PDF_METADATA_AUTHOR, "Desks Project")
        self.canvas.set_pdf_metadata(
            CAIRO_PDF_METADATA_SUBJECT,
            f"{self.meta.audience} ({self.meta.platform_label})",
        )
        self.canvas.set_pdf_metadata(
            CAIRO_PDF_METADATA_CREATOR, "Desks Documentation Builder (Cairo/Pango)"
        )

        self.page_num = 1
        self.fig_num = 0
        self.toc_recorded = []
        self.y = MARGIN_T

        self._draw_cover_and_toc()

        idx = 0
        total_blocks = len(self.blocks)
        while idx < total_blocks:
            block = self.blocks[idx]
            next_block = self.blocks[idx + 1] if idx + 1 < total_blocks else None
            next2_block = self.blocks[idx + 2] if idx + 2 < total_blocks else None
            self._render_block(block, next_block, next2_block)
            idx += 1

        self._draw_footer()
        self.canvas.show_page()
        self.total_pages = self.page_num

        if not self.dry_run:
            self._add_pdf_outlines()

        self.canvas.close()

    def _add_pdf_outlines(self) -> None:
        parent_h2 = CAIRO_PDF_OUTLINE_ROOT
        for entry in self.toc_recorded:
            dest = f"page={entry.page} pos=[0 {int(max(0, entry.y - 12))}]"
            if entry.level == 2:
                parent_h2 = self.canvas.add_outline(
                    CAIRO_PDF_OUTLINE_ROOT,
                    entry.title,
                    dest,
                    CAIRO_PDF_OUTLINE_FLAG_OPEN,
                )
            elif entry.level == 3:
                self.canvas.add_outline(parent_h2, entry.title, dest, 0)

    def _bottom_limit(self) -> float:
        return PAGE_H - MARGIN_B

    def _remaining(self) -> float:
        return self._bottom_limit() - self.y

    def _new_page(self) -> None:
        self._draw_footer()
        self.canvas.show_page()
        self.page_num += 1
        self._draw_header()
        self.y = MARGIN_T

    def _ensure_space(self, needed: float) -> None:
        if self._remaining() < needed and self.y > MARGIN_T + 2:
            self._new_page()

    def _draw_header(self) -> None:
        if self.page_num <= 1:
            return
        self.canvas.draw_text(
            MARGIN_L,
            24,
            self.meta.title,
            width=CONTENT_W * 0.65,
            font="Noto Sans 8.2",
            color="#64748B",
        )
        self.canvas.draw_text(
            MARGIN_L + CONTENT_W * 0.65,
            24,
            f"Платформа: {self.platform_slug}",
            width=CONTENT_W * 0.35,
            font="Noto Sans 8.2",
            color="#64748B",
            align=PANGO_ALIGN_RIGHT,
        )
        self.canvas.line(
            MARGIN_L, 42, PAGE_W - MARGIN_R, 42, color="#E2E8F0", width=0.8
        )

    def _draw_footer(self) -> None:
        fy = PAGE_H - 34
        self.canvas.line(
            MARGIN_L, fy - 7, PAGE_W - MARGIN_R, fy - 7, color="#E2E8F0", width=0.8
        )
        self.canvas.draw_text(
            MARGIN_L,
            fy,
            f"Desks — {self.meta.audience} ({self.platform_slug})",
            width=CONTENT_W * 0.7,
            font="Noto Sans 8.2",
            color="#64748B",
        )
        page_label = (
            f"Стр. {self.page_num} из {self.total_pages}"
            if not self.dry_run
            else f"Стр. {self.page_num}"
        )
        self.canvas.draw_text(
            MARGIN_L + CONTENT_W * 0.7,
            fy,
            page_label,
            width=CONTENT_W * 0.3,
            font="Noto Sans 8.2",
            color="#64748B",
            align=PANGO_ALIGN_RIGHT,
        )

    def _draw_cover_and_toc(self) -> None:
        # Dynamic hero card measurement so title never overlaps subtitle
        hero_y = 38.0
        text_x = MARGIN_L + (94 if APP_ICON_PATH.exists() else 24)
        text_w = MARGIN_L + CONTENT_W - text_x - 20

        _, title_h = self.canvas.measure_text(
            self.meta.title,
            width=text_w,
            font="Noto Sans Bold 20",
            spacing=2.5,
        )
        sub_text = f"Платформа: {self.meta.platform_label}"
        _, sub_h = self.canvas.measure_text(
            sub_text,
            width=text_w,
            font="Noto Sans 10",
            spacing=2.0,
        )
        hero_h = max(116.0, 44.0 + title_h + 8.0 + sub_h + 18.0)

        self.canvas.rect(
            MARGIN_L, hero_y, CONTENT_W, hero_h, fill="#0F172A", radius=12
        )
        # Left blue accent bar inside hero
        self.canvas.rect(MARGIN_L, hero_y, 9, hero_h, fill="#0079BF", radius=4)
        self.canvas.rect(MARGIN_L + 4, hero_y, 5, hero_h, fill="#0079BF")

        # App icon centered vertically
        if APP_ICON_PATH.exists():
            icon_sz = 56.0
            self.canvas.draw_png(
                APP_ICON_PATH,
                MARGIN_L + 22,
                hero_y + (hero_h - icon_sz) / 2.0,
                icon_sz,
                icon_sz,
                radius=12,
            )

        # Audience pill
        pill_text = f"{self.meta.audience.upper()}  •  {self.platform_slug.upper()}"
        pill_w, _ = self.canvas.measure_text(pill_text, font="Noto Sans Bold 8")
        self.canvas.rect(
            text_x,
            hero_y + 16,
            min(pill_w + 16, text_w),
            18,
            fill="#1D4ED8",
            radius=9.0,
        )
        self.canvas.draw_text(
            text_x + 8,
            hero_y + 19.5,
            pill_text,
            width=text_w - 16,
            font="Noto Sans Bold 8",
            color="#FFFFFF",
        )

        # Title + Subtitle
        title_y = hero_y + 42
        actual_title_h = self.canvas.draw_text(
            text_x,
            title_y,
            self.meta.title,
            width=text_w,
            font="Noto Sans Bold 20",
            color="#FFFFFF",
            spacing=2.5,
        )
        self.canvas.draw_text(
            text_x,
            title_y + actual_title_h + 8,
            sub_text,
            width=text_w,
            font="Noto Sans 10",
            color="#CBD5E1",
            spacing=2.0,
        )

        self.y = hero_y + hero_h + 14

        # Metadata box
        if self.meta.meta_lines:
            meta_markup = "\n".join(inline_to_pango(l) for l in self.meta.meta_lines)
            _, mh = self.canvas.measure_text(
                meta_markup,
                width=CONTENT_W - 26,
                font="Noto Sans 9.5",
                spacing=3.0,
                markup=True,
            )
            box_h = mh + 16
            self.canvas.rect(
                MARGIN_L,
                self.y,
                CONTENT_W,
                box_h,
                fill="#F8FAFC",
                stroke="#CBD5E1",
                line_width=0.9,
                radius=8,
            )
            self.canvas.draw_text(
                MARGIN_L + 13,
                self.y + 8,
                meta_markup,
                width=CONTENT_W - 26,
                font="Noto Sans 9.5",
                color="#334155",
                spacing=3.0,
                markup=True,
            )
            self.y += box_h + 16

        # Table of Contents
        toc_entries = self.toc_reference
        if not toc_entries:
            toc_entries = [
                TocEntry(
                    level=b.level,
                    title=strip_markdown(b.text),
                    page=1,
                    y=0.0,
                )
                for b in self.blocks
                if isinstance(b, HeadingBlock) and b.level in (2, 3)
            ]

        if toc_entries:
            self.canvas.draw_text(
                MARGIN_L,
                self.y,
                "Содержание",
                width=CONTENT_W,
                font="Noto Sans Bold 13.5",
                color="#0F172A",
            )
            self.y += 20
            self.canvas.line(
                MARGIN_L, self.y, PAGE_W - MARGIN_R, self.y, color="#CBD5E1", width=1.0
            )
            self.y += 8

            for entry in toc_entries:
                is_h2 = entry.level == 2
                indent = 0.0 if is_h2 else 15.0
                font = "Noto Sans Bold 9.6" if is_h2 else "Noto Sans 9.0"
                color = "#0F172A" if is_h2 else "#475569"
                row_h = 15.5 if is_h2 else 13.5
                self._ensure_space(row_h + 4)

                dest_attr = f"page={entry.page} pos=[0 {int(max(0, entry.y - 12))}]"
                if not self.dry_run:
                    self.canvas.tag_begin("Link", dest_attr)

                self.canvas.draw_text(
                    MARGIN_L + indent,
                    self.y,
                    entry.title,
                    width=CONTENT_W - indent - 38,
                    font=font,
                    color=color,
                )
                self.canvas.draw_text(
                    PAGE_W - MARGIN_R - 32,
                    self.y,
                    str(entry.page),
                    width=32,
                    font=font,
                    color="#1D4ED8" if is_h2 else "#64748B",
                    align=PANGO_ALIGN_RIGHT,
                )

                if not self.dry_run:
                    self.canvas.tag_end("Link")

                if is_h2:
                    self.canvas.line(
                        MARGIN_L,
                        self.y + row_h - 1.5,
                        PAGE_W - MARGIN_R,
                        self.y + row_h - 1.5,
                        color="#F1F5F9",
                        width=0.6,
                    )
                self.y += row_h

            # Start main body cleanly on page 2
            self._new_page()

    # -----------------------------------------------------------------------
    # Block Renderers
    # -----------------------------------------------------------------------

    def _estimate_first_line_height(
        self, block: Block | None, following: Block | None = None
    ) -> float:
        if block is None:
            return 0.0
        max_page = PAGE_H - MARGIN_T - MARGIN_B - 60.0
        if isinstance(block, HeadingBlock):
            nested = self._estimate_first_line_height(following)
            return min(34.0 + nested, max_page)
        if isinstance(block, ImageBlock):
            return 220.0
        if isinstance(block, TableBlock):
            return 92.0
        if isinstance(block, CodeBlock):
            _, ch = self.canvas.measure_text(
                block.code,
                width=CONTENT_W - 28.0,
                font="Noto Sans Mono 8.6",
                spacing=2.2,
            )
            box_h = ch + 26.0
            return box_h if box_h <= max_page else 90.0
        if isinstance(block, ParagraphBlock):
            markup = inline_to_pango(block.text)
            _, th = self.canvas.measure_text(
                markup,
                width=CONTENT_W,
                font="Noto Sans 10",
                spacing=3.0,
                markup=True,
            )
            return min(th + 10.0, 96.0)
        return 62.0

    def _render_block(
        self,
        block: Block,
        next_block: Block | None,
        next2_block: Block | None = None,
    ) -> None:
        if isinstance(block, HeadingBlock):
            self._render_heading(block, next_block, next2_block)
        elif isinstance(block, ParagraphBlock):
            self._render_paragraph(block)
        elif isinstance(block, ListBlock):
            self._render_list(block)
        elif isinstance(block, CodeBlock):
            self._render_code(block)
        elif isinstance(block, TableBlock):
            self._render_table(block)
        elif isinstance(block, QuoteBlock):
            self._render_quote(block)
        elif isinstance(block, ImageBlock):
            self._render_image(block)
        elif isinstance(block, RuleBlock):
            self._render_rule()

    def _render_heading(
        self,
        block: HeadingBlock,
        next_block: Block | None,
        next2_block: Block | None = None,
    ) -> None:
        plain = strip_markdown(block.text)
        markup = inline_to_pango(block.text)
        keep_extra = self._estimate_first_line_height(next_block, next2_block)

        if block.level == 2:
            top_pad = 14.0 if self.y > MARGIN_T + 4 else 0.0
            _, th = self.canvas.measure_text(
                markup,
                width=CONTENT_W - 12,
                font="Noto Sans Bold 15",
                spacing=2.0,
                markup=True,
            )
            self._ensure_space(top_pad + th + 16 + keep_extra)
            if self.y > MARGIN_T + 4:
                self.y += top_pad
            self.toc_recorded.append(
                TocEntry(level=2, title=plain, page=self.page_num, y=self.y)
            )
            self.canvas.rect(
                MARGIN_L, self.y + 1, 4, th + 2, fill="#0079BF", radius=2
            )
            h = self.canvas.draw_text(
                MARGIN_L + 11,
                self.y,
                markup,
                width=CONTENT_W - 11,
                font="Noto Sans Bold 15",
                color="#0F172A",
                spacing=2.0,
                markup=True,
            )
            self.y += h + 5
            self.canvas.line(
                MARGIN_L, self.y, PAGE_W - MARGIN_R, self.y, color="#E2E8F0", width=0.9
            )
            self.y += 9
        elif block.level == 3:
            top_pad = 11.0 if self.y > MARGIN_T + 4 else 0.0
            _, th = self.canvas.measure_text(
                markup,
                width=CONTENT_W,
                font="Noto Sans Bold 12.2",
                spacing=2.0,
                markup=True,
            )
            self._ensure_space(top_pad + th + 10 + keep_extra)
            if self.y > MARGIN_T + 4:
                self.y += top_pad
            self.toc_recorded.append(
                TocEntry(level=3, title=plain, page=self.page_num, y=self.y)
            )
            h = self.canvas.draw_text(
                MARGIN_L,
                self.y,
                markup,
                width=CONTENT_W,
                font="Noto Sans Bold 12.2",
                color="#1E3A8A",
                spacing=2.0,
                markup=True,
            )
            self.y += h + 6
        else:
            top_pad = 8.0 if self.y > MARGIN_T + 4 else 0.0
            _, th = self.canvas.measure_text(
                markup,
                width=CONTENT_W,
                font="Noto Sans Bold 10.6",
                spacing=2.0,
                markup=True,
            )
            self._ensure_space(top_pad + th + 8 + keep_extra)
            if self.y > MARGIN_T + 4:
                self.y += top_pad
            h = self.canvas.draw_text(
                MARGIN_L,
                self.y,
                markup,
                width=CONTENT_W,
                font="Noto Sans Bold 10.6",
                color="#334155",
                spacing=2.0,
                markup=True,
            )
            self.y += h + 5

    def _render_paragraph(self, block: ParagraphBlock) -> None:
        markup = inline_to_pango(block.text)
        _, th = self.canvas.measure_text(
            markup,
            width=CONTENT_W,
            font="Noto Sans 10",
            spacing=3.0,
            markup=True,
        )
        self._ensure_space(min(th + 4, 140.0))
        h = self.canvas.draw_text(
            MARGIN_L,
            self.y,
            markup,
            width=CONTENT_W,
            font="Noto Sans 10",
            color="#1E293B",
            spacing=3.0,
            markup=True,
        )
        self.y += h + 7.5

    def _render_list(self, block: ListBlock) -> None:
        for item in block.items:
            indent = item.level * 15.0
            bullet_w = 18.0 if item.ordered else 12.0
            text_x = MARGIN_L + indent + bullet_w
            text_w = CONTENT_W - indent - bullet_w
            markup = inline_to_pango(item.text)
            _, th = self.canvas.measure_text(
                markup,
                width=text_w,
                font="Noto Sans 9.8",
                spacing=2.8,
                markup=True,
            )
            self._ensure_space(min(th + 4, 90.0))

            if item.ordered:
                self.canvas.draw_text(
                    MARGIN_L + indent,
                    self.y,
                    item.marker,
                    width=bullet_w - 2,
                    font="Noto Sans Bold 9.6",
                    color="#0079BF",
                )
            else:
                bullet_char = "•" if item.level == 0 else "◦"
                self.canvas.draw_text(
                    MARGIN_L + indent + 2,
                    self.y - 0.5,
                    bullet_char,
                    width=10,
                    font="Noto Sans Bold 10.5",
                    color="#0079BF",
                )

            h = self.canvas.draw_text(
                text_x,
                self.y,
                markup,
                width=text_w,
                font="Noto Sans 9.8",
                color="#1E293B",
                spacing=2.8,
                markup=True,
            )
            self.y += h + 4.5
        self.y += 3.5

    def _render_code(self, block: CodeBlock) -> None:
        code_lines = block.code.split("\n")
        pad_x = 12.0
        pad_y = 8.5
        code_w = CONTENT_W - 2 * pad_x - 4
        font = "Noto Sans Mono 8.6"

        # Measure full block height
        full_text = block.code
        _, total_h = self.canvas.measure_text(
            full_text, width=code_w, font=font, spacing=2.2
        )
        box_h = total_h + 2 * pad_y

        # Keep whole code block together if it fits on a single page
        if box_h <= (PAGE_H - MARGIN_T - MARGIN_B - 10):
            self._ensure_space(box_h + 8)
            self._draw_code_chunk(full_text, block.lang, box_h, pad_x, pad_y, code_w, font)
            return

        # Otherwise split cleanly by lines across pages
        chunk: list[str] = []
        first_chunk = True
        for line in code_lines:
            candidate = "\n".join(chunk + [line])
            _, ch = self.canvas.measure_text(
                candidate, width=code_w, font=font, spacing=2.2
            )
            if chunk and (ch + 2 * pad_y + 8 > self._remaining()):
                text_out = "\n".join(chunk)
                _, actual_h = self.canvas.measure_text(
                    text_out, width=code_w, font=font, spacing=2.2
                )
                self._draw_code_chunk(
                    text_out,
                    block.lang if first_chunk else "",
                    actual_h + 2 * pad_y,
                    pad_x,
                    pad_y,
                    code_w,
                    font,
                )
                first_chunk = False
                self._new_page()
                chunk = [line]
            else:
                chunk.append(line)
        if chunk:
            text_out = "\n".join(chunk)
            _, actual_h = self.canvas.measure_text(
                text_out, width=code_w, font=font, spacing=2.2
            )
            self._draw_code_chunk(
                text_out,
                block.lang if first_chunk else "",
                actual_h + 2 * pad_y,
                pad_x,
                pad_y,
                code_w,
                font,
            )

    def _draw_code_chunk(
        self,
        text: str,
        lang: str,
        box_h: float,
        pad_x: float,
        pad_y: float,
        code_w: float,
        font: str,
    ) -> None:
        self.canvas.rect(
            MARGIN_L,
            self.y,
            CONTENT_W,
            box_h,
            fill="#F1F5F9",
            stroke="#CBD5E1",
            line_width=0.8,
            radius=6,
        )
        self.canvas.rect(MARGIN_L, self.y, 3.5, box_h, fill="#3B82F6", radius=2)
        if lang:
            self.canvas.draw_text(
                PAGE_W - MARGIN_R - 64,
                self.y + 4,
                lang.upper(),
                width=56,
                font="Noto Sans Bold 7.0",
                color="#64748B",
                align=PANGO_ALIGN_RIGHT,
            )
        self.canvas.draw_text(
            MARGIN_L + pad_x + 2,
            self.y + pad_y,
            text,
            width=code_w,
            font=font,
            color="#0F172A",
            spacing=2.2,
        )
        self.y += box_h + 9.0

    def _compute_table_widths(self, block: TableBlock) -> list[float]:
        cols = len(block.headers)
        if cols == 1:
            return [CONTENT_W]

        weights: list[float] = []
        for c in range(cols):
            samples = [len(strip_markdown(block.headers[c]))]
            for row in block.rows:
                samples.append(min(len(strip_markdown(row[c])), 75))
            # Blend average and max so short columns (e.g. HEX/status) stay compact
            max_len = max(samples)
            avg_len = sum(samples) / len(samples)
            weights.append(max(10.0, 0.45 * max_len + 0.55 * avg_len))

        total_w = sum(weights)
        min_col = max(56.0, CONTENT_W * 0.12)
        widths = [max(min_col, CONTENT_W * (w / total_w)) for w in weights]
        scale = CONTENT_W / sum(widths)
        return [w * scale for w in widths]

    def _measure_table_row(
        self, cells: list[str], widths: list[float], *, font: str, pad_x: float, pad_y: float
    ) -> float:
        max_h = 0.0
        for cell, cw in zip(cells, widths):
            markup = inline_to_pango(cell)
            _, h = self.canvas.measure_text(
                markup,
                width=cw - 2 * pad_x,
                font=font,
                spacing=2.2,
                markup=True,
            )
            if h > max_h:
                max_h = h
        return max_h + 2 * pad_y

    def _draw_table_row(
        self,
        cells: list[str],
        widths: list[float],
        row_h: float,
        *,
        bg: str,
        fg: str,
        font: str,
        pad_x: float,
        pad_y: float,
        header: bool = False,
    ) -> None:
        self.canvas.rect(
            MARGIN_L,
            self.y,
            CONTENT_W,
            row_h,
            fill=bg,
            stroke="#CBD5E1",
            line_width=0.6,
        )
        cx = MARGIN_L
        for i, (cell, cw) in enumerate(zip(cells, widths)):
            if i > 0:
                self.canvas.line(
                    cx,
                    self.y,
                    cx,
                    self.y + row_h,
                    color="#93C5FD" if header else "#E2E8F0",
                    width=0.5,
                )
            markup = (
                f"<b>{html.escape(strip_markdown(cell), quote=False)}</b>"
                if header
                else inline_to_pango(cell)
            )
            self.canvas.draw_text(
                cx + pad_x,
                self.y + pad_y,
                markup,
                width=cw - 2 * pad_x,
                font=font,
                color=fg,
                spacing=2.2,
                markup=True,
            )
            cx += cw
        self.y += row_h

    def _render_table(self, block: TableBlock) -> None:
        widths = self._compute_table_widths(block)
        pad_x = 7.0
        pad_y = 6.0
        header_font = "Noto Sans Bold 9.0"
        body_font = "Noto Sans 9.0"

        header_h = self._measure_table_row(
            block.headers, widths, font=header_font, pad_x=pad_x, pad_y=pad_y
        )
        first_row_h = (
            self._measure_table_row(
                block.rows[0], widths, font=body_font, pad_x=pad_x, pad_y=pad_y
            )
            if block.rows
            else 0.0
        )

        # Keep header + at least the first data row together
        self._ensure_space(header_h + first_row_h + 10)
        self._draw_table_row(
            block.headers,
            widths,
            header_h,
            bg="#1E3A8A",
            fg="#FFFFFF",
            font=header_font,
            pad_x=pad_x,
            pad_y=pad_y,
            header=True,
        )

        for r_idx, row in enumerate(block.rows):
            rh = self._measure_table_row(
                row, widths, font=body_font, pad_x=pad_x, pad_y=pad_y
            )
            if self._remaining() < rh + 6:
                self._new_page()
                # Re-render table header on continuation page
                self._draw_table_row(
                    block.headers,
                    widths,
                    header_h,
                    bg="#1E3A8A",
                    fg="#FFFFFF",
                    font=header_font,
                    pad_x=pad_x,
                    pad_y=pad_y,
                    header=True,
                )
            bg = "#FFFFFF" if r_idx % 2 == 0 else "#F8FAFC"
            self._draw_table_row(
                row,
                widths,
                rh,
                bg=bg,
                fg="#1E293B",
                font=body_font,
                pad_x=pad_x,
                pad_y=pad_y,
            )

        self.y += 10.0

    def _render_quote(self, block: QuoteBlock) -> None:
        plain = strip_markdown(block.text)
        lower = plain.lower()
        if lower.startswith(("внимание", "осторожно", "запрещённые")):
            bg, border, stripe, fg = "#FEF2F2", "#FECACA", "#DC2626", "#7F1D1D"
        elif lower.startswith("важно"):
            bg, border, stripe, fg = "#EFF6FF", "#BFDBFE", "#2563EB", "#1E3A8A"
        elif lower.startswith("совет"):
            bg, border, stripe, fg = "#ECFDF5", "#A7F3D0", "#059669", "#065F46"
        else:
            bg, border, stripe, fg = "#F8FAFC", "#CBD5E1", "#64748B", "#334155"

        markup = inline_to_pango(block.text)
        pad_x = 14.0
        pad_y = 9.0
        _, th = self.canvas.measure_text(
            markup,
            width=CONTENT_W - 2 * pad_x - 4,
            font="Noto Sans 9.6",
            spacing=2.8,
            markup=True,
        )
        box_h = th + 2 * pad_y
        self._ensure_space(box_h + 8)
        self.canvas.rect(
            MARGIN_L,
            self.y,
            CONTENT_W,
            box_h,
            fill=bg,
            stroke=border,
            line_width=0.8,
            radius=6,
        )
        self.canvas.rect(MARGIN_L, self.y, 4.0, box_h, fill=stripe, radius=2)
        self.canvas.draw_text(
            MARGIN_L + pad_x + 2,
            self.y + pad_y,
            markup,
            width=CONTENT_W - 2 * pad_x - 4,
            font="Noto Sans 9.6",
            color=fg,
            spacing=2.8,
            markup=True,
        )
        self.y += box_h + 9.5

    def _render_image(self, block: ImageBlock) -> None:
        img_path = (self.base_dir / block.src).resolve()
        if not img_path.exists():
            raise FileNotFoundError(
                f"Image referenced in {self.md_path} not found: {block.src} ({img_path})"
            )

        self.fig_num += 1
        with Image.open(img_path) as im:
            iw, ih = im.size

        max_w = CONTENT_W - 8
        max_h = 246.0
        scale = min(max_w / iw, max_h / ih)
        draw_w = iw * scale
        draw_h = ih * scale

        caption = f"Рис. {self.fig_num}. {block.alt}" if block.alt else f"Рис. {self.fig_num}"
        _, cap_h = self.canvas.measure_text(
            caption,
            width=CONTENT_W - 16,
            font="Noto Sans Italic 9.0",
            align=PANGO_ALIGN_CENTER,
        )
        total_needed = draw_h + 10 + cap_h + 14
        self._ensure_space(total_needed)

        ix = MARGIN_L + (CONTENT_W - draw_w) / 2.0
        iy = self.y + 3

        # Subtle frame + shadow
        self.canvas.rect(
            ix + 2, iy + 2.5, draw_w, draw_h, fill="#0F172A", fill_alpha=0.08, radius=6
        )
        self.canvas.draw_png(img_path, ix, iy, draw_w, draw_h, radius=6)
        self.canvas.rect(
            ix, iy, draw_w, draw_h, stroke="#CBD5E1", line_width=0.9, radius=6
        )

        self.y = iy + draw_h + 7
        h = self.canvas.draw_text(
            MARGIN_L + 8,
            self.y,
            caption,
            width=CONTENT_W - 16,
            font="Noto Sans Italic 9.0",
            color="#475569",
            align=PANGO_ALIGN_CENTER,
        )
        self.y += h + 12.0

    def _render_rule(self) -> None:
        self._ensure_space(16)
        self.y += 4
        self.canvas.line(
            MARGIN_L, self.y, PAGE_W - MARGIN_R, self.y, color="#CBD5E1", width=0.9
        )
        self.y += 10


# ---------------------------------------------------------------------------
# Discovery & CLI
# ---------------------------------------------------------------------------


def discover_guides() -> list[tuple[Path, Path, str, str]]:
    """Find all platform Markdown guides under docs/{user,developer}/<platform>/."""
    guides: list[tuple[Path, Path, str, str]] = []
    docs_root = REPO_ROOT / "docs"
    specs = [
        ("user", "Руководство пользователя"),
        ("developer", "Руководство разработчика"),
    ]
    for folder, audience in specs:
        base = docs_root / folder
        if not base.exists():
            continue
        for platform_dir in sorted(p for p in base.iterdir() if p.is_dir()):
            for md_file in sorted(platform_dir.glob("*.md")):
                if md_file.name.lower() == "readme.md":
                    continue
                pdf_file = md_file.with_suffix(".pdf")
                guides.append((md_file, pdf_file, audience, platform_dir.name))
    return guides


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Build PDF versions of all Desks Markdown guides."
    )
    parser.add_argument(
        "--platform",
        help="Limit PDF generation to a single platform slug (e.g. linux-deb).",
    )
    args = parser.parse_args()

    guides = discover_guides()
    if args.platform:
        guides = [g for g in guides if g[3] == args.platform]

    if not guides:
        print("No Markdown guides found under docs/{user,developer}/<platform>/", file=sys.stderr)
        return 1

    for md_file, pdf_file, audience, platform_slug in guides:
        renderer = PdfDocRenderer(
            md_path=md_file,
            pdf_path=pdf_file,
            audience=audience,
            platform_slug=platform_slug,
        )
        pages = renderer.render()
        rel_md = md_file.relative_to(REPO_ROOT)
        rel_pdf = pdf_file.relative_to(REPO_ROOT)
        print(f"Built {rel_pdf} ({pages} pages) <- {rel_md}")

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
