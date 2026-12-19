from database import get_db_connection
from fastapi.testclient import TestClient
from main import app

ALLOWED_POSITIONS = {
    "standing",
    "kneeling",
    "seated",
    "prone",
    "supine",
    "inverted",
    "arm_balance",
}

client = TestClient(app)


def test_get_poses_returns_pose_attributes() -> None:
    response = client.get("/api/poses")

    assert response.status_code == 200
    poses = response.json()
    assert len(poses) == 54
    for pose in poses:
        assert isinstance(pose["is_asymmetric"], bool), pose["name_en"]
        assert pose["body_position"] in ALLOWED_POSITIONS, pose["name_en"]


def test_all_poses_in_db_are_marked() -> None:
    conn = get_db_connection()
    try:
        with conn.cursor() as cursor:
            cursor.execute(
                "SELECT name_en FROM poses "
                "WHERE is_asymmetric IS NULL OR body_position IS NULL"
            )
            rows = cursor.fetchall()
            unmarked = [dict(row)["name_en"] for row in rows]
    finally:
        conn.close()

    assert unmarked == []
