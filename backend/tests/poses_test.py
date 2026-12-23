import re
from pathlib import Path
from unittest.mock import MagicMock

import main
import pytest
from fastapi.testclient import TestClient

SQL_DIR = Path(__file__).resolve().parent.parent / "sql"

ALLOWED_POSITIONS = {
    "standing",
    "kneeling",
    "seated",
    "prone",
    "supine",
    "inverted",
    "arm_balance",
}

# name_en — третья строка в каждой записи INSERT сида
SEED_NAME_RE = re.compile(
    r"^\s+\(\s*\n\s+'(?:[^']|'')*',\s*'(?:[^']|'')*',\s*'((?:[^']|'')*)'",
    re.MULTILINE,
)
# строки разметки: ('Name', TRUE|FALSE, 'position')
MARK_ROW_RE = re.compile(r"\('((?:[^']|'')*)',\s*(TRUE|FALSE),\s*'([a-z_]+)'\)")


def test_get_poses_returns_pose_attributes(monkeypatch: pytest.MonkeyPatch) -> None:
    rows = [
        {
            "id": 1,
            "name_en": "Warrior I",
            "audio_url": None,
            "is_asymmetric": True,
            "body_position": "standing",
        },
        {
            "id": 2,
            "name_en": "Corpse Pose",
            "audio_url": None,
            "is_asymmetric": False,
            "body_position": "supine",
        },
    ]
    connection = MagicMock()
    cursor = connection.cursor.return_value.__enter__.return_value
    cursor.fetchall.return_value = rows
    monkeypatch.setattr(main, "get_db_connection", lambda: connection)

    response = TestClient(main.app).get("/api/poses")

    assert response.status_code == 200
    poses = response.json()
    assert [p["is_asymmetric"] for p in poses] == [True, False]
    assert [p["body_position"] for p in poses] == ["standing", "supine"]
    query = cursor.execute.call_args.args[0]
    assert "is_asymmetric" in query
    assert "body_position" in query


def test_migration_marks_every_seeded_pose() -> None:
    seed = (SQL_DIR / "02_seed_poses.sql").read_text(encoding="utf-8")
    migration = (SQL_DIR / "07_asymmetrical_poses.sql").read_text(encoding="utf-8")

    seeded = {m.replace("''", "'") for m in SEED_NAME_RE.findall(seed)}
    marks = MARK_ROW_RE.findall(migration)
    marked_names = [name.replace("''", "'") for name, _, _ in marks]

    assert len(marked_names) == len(set(marked_names)), "поза размечена дважды"
    assert set(marked_names) == seeded
    assert {position for _, _, position in marks} <= ALLOWED_POSITIONS
