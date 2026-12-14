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
            134,
            "#FEF3C7",
            "#D97706",
            "#92400E",
            "1. Presentation Layer (Flutter UI + BLoC / Cubit)",
            [
                ("Маршруты (GoRouter)", "/splash, /login, /register,\n/boards, /boards/today,\n/boards/:boardId, /settings"),
                ("State Management", "AuthBloc, BoardsBloc (seq),\nBoardDetailBloc, CardCheck-\nlistCubit, TodayBoardBloc"),
                ("UI и маппинг ошибок", "Меню, Create/EditCard,\nCardChecklistSection,\nCardTransfer/PreviewDialog"),
            ],
        ),
        (
            248,
            136,
            "#E0F2FE",
            "#0284C7",
            "#075985",
            "2. Application Layer (Use-Case Services)",
            [
                ("AuthService", "register, login, logout,\ngetCurrentUser,\nsessionChanges"),
                ("Kanban Services", "BoardsService, BoardDetail-\nService (+чек-лист DnD),\nTodayBoardService"),
                ("Settings Services", "BackupService (manual/start/\nrestore), UserPreferences-\nService (watch, setToday)"),
            ],
        ),
        (
            408,
            136,
            "#DCFCE7",
            "#16A34A",
            "#166534",
            "3. Domain Layer (Pure Dart — без Flutter и SQLite; fpdart + freezed)",
            [
                ("Entities & Aggregates", "User, Board, List, Card,\nChecklistItem/Draft/Progress,\nTodayBoard, Backup/Prefs"),
                ("Value Objects & Policy", "UniqueId, Email, Password,\nTitles (+ChecklistItem),\nPosition, TodayBoardRules"),
                ("Ports & Failures", "IAuth/IKanban/IUserPrefs/\nIBackup*, Auth/Kanban/\nBackup/SettingsFailure"),
            ],
        ),
        (
            568,
            140,
            "#F1F5F9",
            "#475569",
            "#1E293B",
            "4. Infrastructure & Core Layer (Linux Desktop / Drift v6 / GTK3)",
            [
                ("SQLite & Backup/Restore", "AppDatabase (v6), Bootstrap,\nBackupExecutor, Restorer\n(v1..v6), AppReloadCtrl"),
                ("DAOs & Keyring", "UsersDao, KanbanDao (+reads\nFrom checklists), Settings,\nGNOME Keyring (.dev)"),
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
    canvas.arrow(mid_x, 224, mid_x, 247, color="#475569")
    canvas.arrow(mid_x, 384, mid_x, 407, color="#475569")
    canvas.arrow(mid_x, 568, mid_x, 544, color="#16A34A")
    canvas.draw_text(
        mid_x + 12,
        547,
        "реализует интерфейсы репозиториев",
        width=260,
        font="Noto Sans Bold 9.5",
        color="#166534",
    )

    for target_y in (157, 316, 476, 638):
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


def _draw_table_box(
    canvas: Canvas,
    tx: float,
    ty: float,
    tw: float,
    th: float,
    tname: str,
    header_col: str,
    cols: list[tuple[str, str, str]],
    footer: str,
    *,
    dashed: bool = False,
) -> None:
    if not dashed:
        canvas.rect(
            tx + 2, ty + 3, tw, th, fill="#0F172A", fill_alpha=0.07, radius=10
        )
    canvas.rect(
        tx,
        ty,
        tw,
        th,
        fill="#FFFFFF" if not dashed else "#FFF5F5",
        stroke="#CBD5E1" if not dashed else "#B04632",
        line_width=1.3 if not dashed else 1.8,
        radius=10,
    )
    canvas.rect(tx, ty, tw, 36, fill=header_col, radius=10)
    canvas.rect(tx, ty + 24, tw, 12, fill=header_col)
    canvas.draw_text(
        tx + 10,
        ty + 8,
        tname,
        width=tw - 20,
        font="Noto Sans Mono Bold 11.0",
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
            canvas.rect(tx + 8, ry + 1, 24, 16, fill=badge_bg, radius=4)
            canvas.draw_text(
                tx + 8,
                ry + 2,
                badge,
                width=24,
                font="Noto Sans Bold 7.8",
                color=badge_fg,
                align=PANGO_ALIGN_CENTER,
            )
        canvas.draw_text(
            tx + 38,
            ry,
            f"<b>{col_name}</b>",
            width=tw - 46,
            font="Noto Sans Mono 8.6",
            color="#0F172A",
            markup=True,
        )
        canvas.draw_text(
            tx + 38,
            ry + 14,
            col_type,
            width=tw - 46,
            font="Noto Sans 8.0",
            color="#64748B",
        )
        ry += 33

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


def generate_er_diagram() -> Path:
    width, height = 1220, 796
    canvas = Canvas.png(width, height, scale=2.0)

    canvas.rect(0, 0, width, height, fill="#F8FAFC")

    canvas.draw_text(
        30,
        18,
        "Логическая и физическая модель данных Desks (SQLite / Drift, schemaVersion = 6)",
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

    top_tables = [
        (
            "users",
            "#1D4ED8",
            [
                ("PK", "id", "TEXT (UUID v4)"),
                ("UK", "email", "TEXT UNIQUE NOCASE"),
                ("", "password_hash", "TEXT (PBKDF2 100k)"),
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
                ("", "position", "REAL (> 0, finite)"),
                ("", "created_at", "INTEGER (UTC ms)"),
            ],
            "IDX: (owner_id,\nposition, id)",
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
                ("FK", "list_id", "→ board_lists(id) CASCADE"),
                ("", "title", "TEXT (1..100)"),
                ("", "description", "TEXT (0..2000, '')"),
                ("", "position", "REAL (> 0, finite)"),
                ("", "color_hex", "TEXT (NULL/#RRGGBB)"),
                ("", "created_at", "INTEGER (UTC ms)"),
            ],
            "IDX: (list_id,\nposition ASC)",
        ),
    ]

    margin_x = 30
    gap = 36
    tw = (width - 2 * margin_x - 3 * gap) / 4.0
    ty = 84
    th = 336

    top_positions: list[tuple[float, float, float, float]] = []
    for i, (tname, header_col, cols, footer) in enumerate(top_tables):
        tx = margin_x + i * (tw + gap)
        top_positions.append((tx, ty, tw, th))
        _draw_table_box(canvas, tx, ty, tw, th, tname, header_col, cols, footer)

    for i in range(3):
        x1 = top_positions[i][0] + top_positions[i][2]
        x2 = top_positions[i + 1][0]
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

    ty2 = 466
    th2 = 264
    bottom_boxes = [
        (
            margin_x,
            255,
            "user_settings",
            "#BE123C",
            [
                ("PK", "user_id", "TEXT FK → users CASCADE"),
                ("", "show_today_board", "INT CHECK (0, 1), def 0"),
            ],
            "Настройки пользователя (v4 → v5;\nотсутствие строки = FALSE)",
            False,
        ),
        (
            margin_x + 275,
            300,
            "backup_settings",
            "#0369A1",
            [
                ("PK", "id", "INTEGER CHECK (id = 1)"),
                ("", "is_enabled / on_startup", "BOOL (DEFAULT 0)"),
                ("", "directory_path / days", "TEXT ('') / INT (1..3650)"),
            ],
            "Синглтон резервного копирования\n(добавлен в миграции v1 → v2)",
            False,
        ),
        (
            margin_x + 595,
            270,
            "«Сегодня» (проекция)",
            "#B04632",
            [
                ("", "Источник", "boards + lists + cards"),
                ("", "Фильтр", "lower(trim(title))=='в работе'"),
            ],
            "Виртуальная доска без таблицы;\nподтягивает пункты чек-листа",
            True,
        ),
        (
            margin_x + 885,
            width - 2 * margin_x - 885,
            "card_checklist_items",
            "#0D9488",
            [
                ("PK", "id", "TEXT (UUID v4)"),
                ("FK", "card_id", "→ cards(id) CASCADE"),
                ("", "title", "TEXT (1..200)"),
                ("", "is_completed", "INT CHECK (0, 1), def 0"),
                ("", "position", "REAL (> 0, finite)"),
            ],
            "IDX: (card_id, position, id)\n(миграция v5 → v6)",
            False,
        ),
    ]

    for bx, bw, tname, header_col, cols, footer, is_dashed in bottom_boxes:
        _draw_table_box(
            canvas,
            bx,
            ty2,
            bw,
            th2,
            tname,
            header_col,
            cols,
            footer,
            dashed=is_dashed,
        )

    # 1:0..1 arrow from users -> user_settings
    ux = top_positions[0][0] + top_positions[0][2] / 2.0
    canvas.arrow(ux, ty + th + 2, ux, ty2 - 2, color="#BE123C", width=2.0)
    canvas.draw_text(
        ux + 8,
        ty + th + 13,
        "1:0..1 (CASCADE)",
        width=140,
        font="Noto Sans Bold 8.5",
        color="#9F1239",
    )

    # 1:N arrow from cards -> card_checklist_items
    cx = top_positions[3][0] + top_positions[3][2] / 2.0
    canvas.arrow(cx, ty + th + 2, cx, ty2 - 2, color="#0D9488", width=2.0)
    canvas.draw_text(
        cx + 8,
        ty + th + 13,
        "1:N (CASCADE)",
        width=130,
        font="Noto Sans Bold 8.5",
        color="#0F766E",
    )

    canvas.rect(
        30,
        746,
        width - 60,
        34,
        fill="#EFF6FF",
        stroke="#BFDBFE",
        line_width=1.0,
        radius=6,
    )
    canvas.draw_text(
        42,
        755,
        "Сортировки: boards, board_lists, cards, card_checklist_items → position ASC, id ASC  (шаг 1024.0, порог < 0.001)  |  миграции v1 → v2 → v3 → v4 → v5 → v6",
        width=width - 84,
        font="Noto Sans 9.2",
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
