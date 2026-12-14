USE db_assistqr;

-- Run once against an existing database. The generated value preserves a
-- readable label for historical classes until the teacher edits a scheduled one.
ALTER TABLE class_sessions
    ADD COLUMN class_name VARCHAR(150) NULL AFTER subject_id;

UPDATE class_sessions AS cs
INNER JOIN subjects AS s ON s.subject_id = cs.subject_id
SET cs.class_name = CONCAT(
    s.name,
    ' - ',
    DATE_FORMAT(cs.session_date, '%d/%m/%Y'),
    ' ',
    TIME_FORMAT(cs.start_time, '%H:%i')
)
WHERE cs.class_name IS NULL;

ALTER TABLE class_sessions
    MODIFY COLUMN class_name VARCHAR(150) NOT NULL;
