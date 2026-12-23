-- Атрибуты поз для генератора тренировок:
--   is_asymmetric  — поза делается на обе стороны
--   body_position  — положение тела (для плавных переходов)
--
-- Миграция идемпотентна: безопасно выполняется при каждом старте бэкенда.
--
-- Почему нет NOT NULL: 02_seed_poses.sql при каждом старте делает
-- INSERT ... ON CONFLICT DO NOTHING без этих колонок. Postgres проверяет
-- NOT NULL до разрешения конфликта, поэтому NOT NULL ломал бы второй запуск.
-- Полноту разметки проверяет тест на GET /api/poses.

ALTER TABLE poses ADD COLUMN IF NOT EXISTS is_asymmetric BOOLEAN;
ALTER TABLE poses ADD COLUMN IF NOT EXISTS body_position TEXT;

-- Допустимые значения положения тела. CHECK, а не ENUM: чтобы добавить или
-- убрать значение, достаточно пересоздать constraint новой миграцией.
-- Создаём только если его ещё нет, чтобы повторный прогон не откатывал
-- набор значений, который позже расширила другая миграция.
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint
        WHERE conname = 'poses_body_position_check'
          AND conrelid = 'poses'::regclass
    ) THEN
        ALTER TABLE poses ADD CONSTRAINT poses_body_position_check
            CHECK (body_position IN ('standing', 'kneeling', 'seated', 'prone', 'supine', 'inverted', 'arm_balance'));
    END IF;
END
$$;

-- Разметка 54 поз. Трогаем только неразмеченные строки, чтобы повторный
-- запуск не перезаписывал правки, внесённые более поздними миграциями.
UPDATE poses AS p
SET is_asymmetric = v.is_asymmetric,
    body_position = v.body_position
FROM (VALUES
    ('Eagle Pose', TRUE, 'standing'),
    ('Bridge Pose', FALSE, 'supine'),
    ('Cobra Pose', FALSE, 'prone'),
    ('Bow Pose', FALSE, 'prone'),
    ('Upward-Facing Dog', FALSE, 'prone'),
    ('Happy Baby Pose', FALSE, 'supine'),
    ('Pigeon Pose', TRUE, 'kneeling'),
    ('Camel Pose', FALSE, 'kneeling'),
    ('Shoulderstand', FALSE, 'inverted'),
    ('Plow Pose', FALSE, 'inverted'),
    ('Fish Pose', FALSE, 'supine'),
    ('Half Moon Pose', TRUE, 'standing'),
    ('Supine Twist', TRUE, 'supine'),
    ('Wind-Relieving Pose', TRUE, 'supine'),
    ('Corpse Pose', FALSE, 'supine'),
    ('Mountain Pose', FALSE, 'standing'),
    ('Child''s Pose', FALSE, 'kneeling'),
    ('Standing Forward Bend', FALSE, 'standing'),
    ('Cat-Cow Pose', FALSE, 'kneeling'),
    ('Garland Pose', FALSE, 'standing'),
    ('Sphinx Pose', FALSE, 'prone'),
    ('Legs Up The Wall', FALSE, 'supine'),
    ('Reclined Bound Angle', FALSE, 'supine'),
    ('Staff Pose', FALSE, 'seated'),
    ('Puppy Pose', FALSE, 'kneeling'),
    ('Downward-Facing Dog', FALSE, 'kneeling'),
    ('Warrior I', TRUE, 'standing'),
    ('Warrior II', TRUE, 'standing'),
    ('Triangle Pose', TRUE, 'standing'),
    ('Tree Pose', TRUE, 'standing'),
    ('Chair Pose', FALSE, 'standing'),
    ('Plank Pose', FALSE, 'arm_balance'),
    ('Low Lunge', TRUE, 'kneeling'),
    ('High Lunge', TRUE, 'standing'),
    ('Locust Pose', FALSE, 'prone'),
    ('Seated Forward Bend', FALSE, 'seated'),
    ('Wide-Legged Forward Fold', FALSE, 'standing'),
    ('Extended Side Angle', TRUE, 'standing'),
    ('Head-to-Knee Pose', TRUE, 'seated'),
    ('Warrior III', TRUE, 'standing'),
    ('Boat Pose', FALSE, 'seated'),
    ('Side Plank', TRUE, 'arm_balance'),
    ('Four-Limbed Staff Pose', FALSE, 'arm_balance'),
    ('Lotus Pose', TRUE, 'seated'),
    ('Revolved Triangle', TRUE, 'standing'),
    ('Revolved Chair Pose', TRUE, 'standing'),
    ('Crow Pose', FALSE, 'arm_balance'),
    ('Headstand', FALSE, 'inverted'),
    ('Handstand', FALSE, 'inverted'),
    ('Wheel Pose', FALSE, 'supine'),
    ('Dancer Pose', TRUE, 'standing'),
    ('Firefly Pose', FALSE, 'arm_balance'),
    ('Scorpion Pose', FALSE, 'inverted'),
    ('King Pigeon Pose', TRUE, 'kneeling')
) AS v(name_en, is_asymmetric, body_position)
WHERE p.name_en = v.name_en
  AND (p.is_asymmetric IS NULL OR p.body_position IS NULL);
