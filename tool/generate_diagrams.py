#!/usr/bin/env python3
"""Generate crisp PNG diagrams for Desks developer documentation."""

from __future__ import annotations

import os
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from cairo_pango import (  # noqa: E402
    PANGO_ALIGN_CENTER,
    Canvas,
)

REPO_ROOT = Path(__file__).resolve().parent.parent
OUT_DIR = REPO_ROOT / "docs" / "assets" / "diagrams"


def generate_architecture_diagram() -> Path:
    width, height = 1120, 742
    canvas = Canvas.png(width, height, scale=2.0)

    canvas.rect(0, 0, width, height, fill="#F8FAFC")

    canvas.draw_text(
        32,
        20,
        "Архитектура Desks: SDD (OpenSpec) + 4-слойный DDD",
        width=width - 64,
        font="Noto Sans Bold 19",
        color="#0F172A",
    )
    canvas.draw_text(
        32,
        50,
        "Зависимости направлены к чистому домену; инфраструктура реализует интерфейсы домена (Dependency Inversion)",
        width=width - 64,
        font="Noto Sans 11.5",
        color="#475569",
    )

    # Left panel: OpenSpec SSOT
    sx, sy, sw, sh = 32, 90, 276, 618
    canvas.rect(
        sx, sy, sw, sh, fill="#EFF6FF", stroke="#3B82F6", line_width=1.8, radius=12
    )
    canvas.rect(sx, sy, sw, 40, fill="#1D4ED8", radius=12)
    canvas.rect(sx, sy + 26, sw, 14, fill="#1D4ED8")
    canvas.draw_text(
        sx + 14,
        sy + 10,
        "OpenSpec (SSOT)",
        width=sw - 28,
        font="Noto Sans Bold 13",
        color="#FFFFFF",
    )

    spec_cards = [
        (
            "Продуктовое ядро",
            "openspec/project.md\nopenspec/specs/\n  • auth/spec.md\n  • kanban/{boards,lists,cards}\n  • kanban/ordering.md\n  • settings/spec.md\n  • use_cases.md, data_model.md",
        ),
        (
            "Кросс-стековые фикстуры",
            "openspec/fixtures/\n  • validation_vectors.json\n  • ordering_vectors.json",
        ),
        (
            "Профили платформ",
            "openspec/platforms/\n  • linux_flutter.md (актуально)\n  • web_symfony.md (целевой)",
        ),
        (
            "Изменения и документация",
            "openspec/changes/\nopenspec/tasks.md\ndocs/user/<platform>/\ndocs/developer/<platform>/",
        ),
    ]
    cy = sy + 54
    for title, body in spec_cards:
        lines = body.count("\n") + 1
        ch = 38 + lines * 18.0
        canvas.rect(
            sx + 12,
            cy,
            sw - 24,
            ch,
            fill="#FFFFFF",
            stroke="#BFDBFE",
            line_width=1.1,
            radius=8,
        )
        canvas.draw_text(
            sx + 22,
            cy + 8,
            title,
            width=sw - 44,
            font="Noto Sans Bold 10.6",
            color="#1E3A8A",
        )
        canvas.draw_text(
            sx + 22,
            cy + 27,
            body,
            width=sw - 44,
            font="Noto Sans Mono 8.6",
            color="#334155",
            spacing=2.2,
        )
        cy += ch + 12

    # Right side: 4 DDD Layers
    lx, lw = 352, 736
    layers = [
        (
            90,
            126,
            "#FEF3C7",
            "#D97706",
            "#92400E",
            "1. Presentation Layer (Flutter UI + BLoC / Cubit)",
            [
                ("Маршруты (GoRouter)", "/splash, /login, /register,\n/boards, /boards/:boardId,\n/settings"),
                ("State Management", "AuthBloc, BoardsBloc (seq),\nBoardDetailBloc (seq),\nBackupSettingsCubit, Dialogs"),
                ("UI и маппинг ошибок", "Меню (доска/колонка/карточка),\nColorPicker/CardTransferDialog,\nбэкап, RestoreConfirmDialog"),
            ],
        ),
        (
            242,
            134,
            "#E0F2FE",
            "#0284C7",
            "#075985",
            "2. Application Layer (Use-Case Services)",
            [
                ("AuthService", "register, login, logout,\ngetCurrentUser,\nsessionChanges"),
                ("Boards & BoardDetail", "watch*, CRUD, update*Color,\nreorderBoards/Lists, moveCard,\nmoveCardToBoard, copyCard"),
                ("BackupService", "load/saveSettings,\nrunManual/StartupBackup,\nrestoreFromBackup"),
            ],
        ),
        (
            402,
            134,
            "#DCFCE7",
            "#16A34A",
            "#166534",
            "3. Domain Layer (Pure Dart — без Flutter и SQLite; fpdart + freezed)",
            [
                ("Entities & Aggregates", "User, Board, List, Card,\nBoardDetail, BoardWithLists,\nBackupSettings/Result, Restore"),
                ("Value Objects & Policy", "UniqueId, Email, Password,\nTitles, BoardColor, Position,\nPaths, Retention, Policy"),
                ("Ports & Failures", "IAuth/IKanban/IBackup*,\nIBackupRestorer, AuthFailure,\nKanbanFailure, BackupFailure"),
            ],
        ),
        (
            568,
            140,
            "#F1F5F9",
            "#475569",
            "#1E293B",
            "4. Infrastructure & Core Layer (Linux Desktop / Drift v4 / GTK3)",
            [
                ("SQLite & Backup/Restore", "AppDatabase (v4), Bootstrap,\nBackupExecutor & Restorer,\nAppReloadController (Isolate)"),
                ("Безопасность и сессия", "PasswordHasher (PBKDF2 100k\nв Isolate.run), GNOME Keyring\n(current_user_id / .dev)"),
                ("Платформа Linux / GTK3", "AppLogger (XDG), GetIt, GTK\nsingle-instance, platform:\nopenUrl, pickDir, pickBackup"),
            ],
        ),
    ]

    for y, h, bg, border, title_col, heading, boxes in layers:
        canvas.rect(
            lx, y, lw, h, fill=bg, stroke=border, line_width=1.8, radius=12
        )
        canvas.draw_text(
            lx + 16,
            y + 9,
            heading,
            width=lw - 32,
            font="Noto Sans Bold 12",
            color=title_col,
        )
        gap = 12
        bw = (lw - 32 - gap * (len(boxes) - 1)) / len(boxes)
        bh = h - 42
        for idx, (btitle, bbody) in enumerate(boxes):
            bx = lx + 16 + idx * (bw + gap)
            by = y + 32
            canvas.rect(
                bx,
                by,
                bw,
                bh,
                fill="#FFFFFF",
                stroke=border,
                line_width=0.9,
                radius=8,
            )
            canvas.draw_text(
                bx + 10,
                by + 7,
                btitle,
                width=bw - 20,
                font="Noto Sans Bold 10.0",
                color="#0F172A",
            )
            canvas.draw_text(
                bx + 10,
                by + 25,
                bbody,
                width=bw - 20,
                font="Noto Sans 9.1",
                color="#334155",
                spacing=2.0,
            )

    mid_x = lx + lw / 2.0
    canvas.arrow(mid_x, 216, mid_x, 241, color="#475569")
    canvas.arrow(mid_x, 376, mid_x, 401, color="#475569")
    canvas.arrow(mid_x, 568, mid_x, 538, color="#16A34A")
    canvas.draw_text(
        mid_x + 12,
        543,
        "реализует интерфейсы репозиториев",
        width=260,
        font="Noto Sans Bold 9.5",
        color="#166534",
    )

    for target_y in (152, 308, 468, 638):
        canvas.arrow(
            sx + sw + 2,
            target_y,
            lx - 4,
            target_y,
            color="#3B82F6",
            width=1.6,
            dashed=True,
        )

    out_path = OUT_DIR / "architecture-ddd.png"
    canvas.write_png(out_path)
    canvas.close()
    return out_path


def generate_er_diagram() -> Path:
    width, height = 1220, 514
    canvas = Canvas.png(width, height, scale=2.0)

    canvas.rect(0, 0, width, height, fill="#F8FAFC")

    canvas.draw_text(
        30,
        18,
        "Логическая и физическая модель данных Desks (SQLite / Drift, schemaVersion = 4)",
        width=width - 60,
        font="Noto Sans Bold 17.5",
        color="#0F172A",
    )
    canvas.draw_text(
        30,
        46,
        "PRAGMA foreign_keys = ON; PRAGMA busy_timeout = 5000; физическое каскадное удаление ON DELETE CASCADE; color_hex (NULL/#RRGGBB)",
        width=width - 60,
        font="Noto Sans 10.6",
        color="#475569",
    )

    tables = [
        (
            "users",
            "#1D4ED8",
            [
                ("PK", "id", "TEXT (UUID v4)"),
                ("UK", "email", "TEXT UNIQUE NOCASE"),
                ("", "password_hash", "TEXT (PBKDF2)"),
                ("", "created_at", "INTEGER (UTC ms)"),
            ],
            "Уникальность email без\nучёта регистра",
        ),
        (
            "boards",
            "#0F766E",
            [
                ("PK", "id", "TEXT (UUID v4)"),
                ("FK", "owner_id", "→ users(id) CASCADE"),
                ("", "title", "TEXT (1..100)"),
                ("", "color_hex", "TEXT (#RRGGBB)"),
                ("", "position", "REAL (> 0)"),
                ("", "created_at", "INTEGER (UTC ms)"),
            ],
            "IDX: (owner_id,\nposition ASC)",
        ),
        (
            "board_lists",
            "#B45309",
            [
                ("PK", "id", "TEXT (UUID v4)"),
                ("FK", "board_id", "→ boards(id) CASCADE"),
                ("", "title", "TEXT (1..100)"),
                ("", "position", "REAL (> 0, finite)"),
                ("", "color_hex", "TEXT (NULL/#RRGGBB)"),
            ],
            "IDX: (board_id,\nposition ASC)",
        ),
        (
            "cards",
            "#7C3AED",
            [
                ("PK", "id", "TEXT (UUID v4)"),
                ("FK", "list_id", "→ board_lists(id) CASC."),
                ("", "title", "TEXT (1..100)"),
                ("", "description", "TEXT (0..2000, '')"),
                ("", "position", "REAL (> 0, finite)"),
                ("", "color_hex", "TEXT (NULL/#RRGGBB)"),
                ("", "created_at", "INTEGER (UTC ms)"),
            ],
            "IDX: (list_id,\nposition ASC)",
        ),
        (
            "backup_settings",
            "#0369A1",
            [
                ("PK", "id", "INTEGER CHECK (id=1)"),
                ("", "is_enabled", "BOOL (DEFAULT 0)"),
                ("", "directory_path", "TEXT (DEFAULT '')"),
                ("", "backup_on_startup", "BOOL (DEFAULT 0)"),
                ("", "retention_days", "INT (1..3650, def 30)"),
            ],
            "Синглтон настроек\n(миграция v1 → v2)",
        ),
    ]

    margin_x = 24
    gap = 26
    tw = (width - 2 * margin_x - 4 * gap) / 5.0
    ty = 84
    th = 360

    positions: list[tuple[float, float, float, float]] = []
    for i, (tname, header_col, cols, footer) in enumerate(tables):
        tx = margin_x + i * (tw + gap)
        positions.append((tx, ty, tw, th))

        canvas.rect(
            tx + 2, ty + 3, tw, th, fill="#0F172A", fill_alpha=0.07, radius=10
        )
        canvas.rect(
            tx, ty, tw, th, fill="#FFFFFF", stroke="#CBD5E1", line_width=1.3, radius=10
        )
        canvas.rect(tx, ty, tw, 36, fill=header_col, radius=10)
        canvas.rect(tx, ty + 24, tw, 12, fill=header_col)
        canvas.draw_text(
            tx + 10,
            ty + 8,
            tname,
            width=tw - 20,
            font="Noto Sans Mono Bold 11.2",
            color="#FFFFFF",
        )

        ry = ty + 46
        for badge, col_name, col_type in cols:
            if badge:
                badge_bg = (
                    "#DBEAFE"
                    if badge == "PK"
                    else ("#FEF3C7" if badge == "FK" else "#E0E7FF")
                )
                badge_fg = (
                    "#1E40AF"
                    if badge == "PK"
                    else ("#92400E" if badge == "FK" else "#3730A3")
                )
                canvas.rect(tx + 7, ry + 1, 22, 16, fill=badge_bg, radius=4)
                canvas.draw_text(
                    tx + 7,
                    ry + 2,
                    badge,
                    width=22,
                    font="Noto Sans Bold 7.8",
                    color=badge_fg,
                    align=PANGO_ALIGN_CENTER,
                )
            canvas.draw_text(
                tx + 33,
                ry,
                f"<b>{col_name}</b>",
                width=tw - 40,
                font="Noto Sans Mono 8.6",
                color="#0F172A",
                markup=True,
            )
            canvas.draw_text(
                tx + 33,
                ry + 14,
                col_type,
                width=tw - 40,
                font="Noto Sans 7.9",
                color="#64748B",
            )
            ry += 34

        canvas.rect(
            tx + 8, ty + th - 48, tw - 16, 40, fill="#F1F5F9", radius=6
        )
        canvas.draw_text(
            tx + 12,
            ty + th - 43,
            footer,
            width=tw - 24,
            font="Noto Sans Mono 7.8",
            color="#334155",
            spacing=1.5,
        )

    for i in range(3):
        x1 = positions[i][0] + positions[i][2]
        x2 = positions[i + 1][0]
        ym = ty + 148
        canvas.arrow(x1 + 2, ym, x2 - 2, ym, color="#475569", width=2.0)
        canvas.draw_text(
            x1,
            ym - 19,
            "1:N",
            width=x2 - x1,
            font="Noto Sans Bold 8.5",
            color="#334155",
            align=PANGO_ALIGN_CENTER,
        )

    canvas.rect(
        24,
        460,
        width - 48,
        34,
        fill="#EFF6FF",
        stroke="#BFDBFE",
        line_width=1.0,
        radius=6,
    )
    canvas.draw_text(
        36,
        469,
        "Канонические сортировки: boards, board_lists, cards → position ASC, id ASC  (шаг 1024.0, порог < 0.001)  |  миграции v1 → v2 → v3 → v4",
        width=width - 72,
        font="Noto Sans 9.4",
        color="#1E3A8A",
    )

    out_path = OUT_DIR / "data-model-er.png"
    canvas.write_png(out_path)
    canvas.close()
    return out_path


def main() -> None:
    os.chdir(REPO_ROOT)
    p1 = generate_architecture_diagram()
    p2 = generate_er_diagram()
    print(f"Generated {p1.relative_to(REPO_ROOT)}")
    print(f"Generated {p2.relative_to(REPO_ROOT)}")


if __name__ == "__main__":
    main()
