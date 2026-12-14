USE db_assistqr;

-- Safe, repeatable fixture seed. This script never truncates or updates existing data.
-- Local demo accounts only; all teachers share the documented teacher test password,
-- and all students share the documented student test password. Never use in production.

INSERT IGNORE INTO users (first_name, last_name, email, password_hash, role)
VALUES
    ('Laura', 'Gomez', 'laura.gomez@assistqr.test', 'AQAAAAIAAYagAAAAEFTF3betsCQQaij3SQM+2e+l7tKOY2n2MafKrxmd/XEbHLU5ksr2+SqvnfrGice3XQ==', 'TEACHER'),
    ('Carlos', 'Fernandez', 'carlos.fernandez@assistqr.test', 'AQAAAAIAAYagAAAAEFTF3betsCQQaij3SQM+2e+l7tKOY2n2MafKrxmd/XEbHLU5ksr2+SqvnfrGice3XQ==', 'TEACHER'),
    ('Ana', 'Lopez', 'ana.lopez@assistqr.test', 'AQAAAAIAAYagAAAAENxappzTEvCPgpOq6FXgvSS0E4o1LlTez7B07HHtmYLgKDrCgcst8Smz4vXKXzkiNA==', 'STUDENT'),
    ('Martin', 'Diaz', 'martin.diaz@assistqr.test', 'AQAAAAIAAYagAAAAENxappzTEvCPgpOq6FXgvSS0E4o1LlTez7B07HHtmYLgKDrCgcst8Smz4vXKXzkiNA==', 'STUDENT');

SET @laura_id = (SELECT user_id FROM users WHERE email = 'laura.gomez@assistqr.test');
SET @carlos_id = (SELECT user_id FROM users WHERE email = 'carlos.fernandez@assistqr.test');
SET @ana_id = (SELECT user_id FROM users WHERE email = 'ana.lopez@assistqr.test');
SET @martin_id = (SELECT user_id FROM users WHERE email = 'martin.diaz@assistqr.test');

INSERT INTO subjects (name, description, teacher_id)
SELECT 'Programming I', 'Introduction to programming', @laura_id
FROM DUAL
WHERE NOT EXISTS (
    SELECT 1 FROM subjects WHERE name = 'Programming I' AND teacher_id = @laura_id
);

INSERT INTO subjects (name, description, teacher_id)
SELECT 'Databases I', 'Introduction to relational databases', @carlos_id
FROM DUAL
WHERE NOT EXISTS (
    SELECT 1 FROM subjects WHERE name = 'Databases I' AND teacher_id = @carlos_id
);

SET @programming_id = (
    SELECT subject_id FROM subjects WHERE name = 'Programming I' AND teacher_id = @laura_id ORDER BY subject_id LIMIT 1
);
SET @databases_id = (
    SELECT subject_id FROM subjects WHERE name = 'Databases I' AND teacher_id = @carlos_id ORDER BY subject_id LIMIT 1
);

INSERT IGNORE INTO enrollments (student_id, subject_id)
VALUES
    (@ana_id, @programming_id),
    (@martin_id, @programming_id),
    (@ana_id, @databases_id);

INSERT INTO class_sessions (
    subject_id,
    class_name,
    session_date,
    start_time,
    end_time,
    qr_token,
    qr_expires_at,
    latitude,
    longitude,
    allowed_radius_meters,
    status,
    qr_active
)
SELECT
    @programming_id,
    'Práctica de programación',
    DATE_SUB(CURRENT_DATE(), INTERVAL 1 DAY),
    '18:00:00',
    '20:00:00',
    'QR-TEST-001',
    DATE_SUB(CURRENT_TIMESTAMP(), INTERVAL 1 DAY),
    -34.60372200,
    -58.38159200,
    50,
    'CLOSED',
    0
FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM class_sessions WHERE qr_token = 'QR-TEST-001');

SET @class_session_id = (
    SELECT class_session_id FROM class_sessions WHERE qr_token = 'QR-TEST-001'
);

INSERT IGNORE INTO attendances (
    class_session_id,
    student_id,
    registration_latitude,
    registration_longitude,
    distance_meters
)
VALUES (
    @class_session_id,
    @ana_id,
    -34.60370000,
    -58.38160000,
    12.50
);

SELECT user_id, first_name, last_name, email, role FROM users
WHERE email LIKE '%@assistqr.test'
ORDER BY user_id;

SELECT s.subject_id, s.name, u.email AS teacher_email
FROM subjects AS s
INNER JOIN users AS u ON u.user_id = s.teacher_id
WHERE s.name IN ('Programming I', 'Databases I');

SELECT class_session_id, subject_id, session_date, status
FROM class_sessions
WHERE qr_token = 'QR-TEST-001';

SELECT attendance_id, class_session_id, student_id, registered_at
FROM attendances
WHERE class_session_id = @class_session_id;
