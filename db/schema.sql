-- SQLite оқу дерекқоры. starts_at жергілікті уақытпен, *_at UTC тек тіркеу уақытында.
-- Мысалдағы пайдаланушылар мен контактілер ойдан шығарылған.
PRAGMA foreign_keys=ON;
BEGIN IMMEDIATE;

CREATE TABLE teams (
    id INTEGER PRIMARY KEY, name TEXT NOT NULL UNIQUE, age_group TEXT NOT NULL
);

CREATE TABLE players (
    id INTEGER PRIMARY KEY, team_id INTEGER NOT NULL REFERENCES teams(id), name TEXT NOT NULL, email TEXT NOT NULL UNIQUE
);

CREATE TABLE coaches (
    id INTEGER PRIMARY KEY, name TEXT NOT NULL, license_level TEXT NOT NULL
);

CREATE TABLE pitches (
    id INTEGER PRIMARY KEY, name TEXT NOT NULL UNIQUE, surface TEXT NOT NULL
);

CREATE TABLE drills (
    id INTEGER PRIMARY KEY, name TEXT NOT NULL UNIQUE, focus TEXT NOT NULL
);

CREATE TABLE sessions (
    id INTEGER PRIMARY KEY,
    coach_id INTEGER NOT NULL REFERENCES coaches(id),
    pitch_id INTEGER NOT NULL REFERENCES pitches(id),
    starts_at TEXT NOT NULL CHECK (datetime(starts_at) IS NOT NULL AND datetime(starts_at)=starts_at),
    duration_min INTEGER NOT NULL CHECK (duration_min BETWEEN 15 AND 180),
    capacity INTEGER NOT NULL CHECK (capacity > 0),
    status TEXT NOT NULL CHECK (status IN ('open','closed'))
);

CREATE TABLE session_drills (
    session_id INTEGER NOT NULL REFERENCES sessions(id),
    drill_id INTEGER NOT NULL REFERENCES drills(id),
    sequence_no INTEGER NOT NULL CHECK (sequence_no > 0),
    PRIMARY KEY(session_id,drill_id), UNIQUE(session_id,sequence_no)
);

CREATE TABLE enrollments (
    id INTEGER PRIMARY KEY,
    player_id INTEGER NOT NULL REFERENCES players(id),
    session_id INTEGER NOT NULL REFERENCES sessions(id),
    registered_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(player_id,session_id)
);


CREATE INDEX ix_session_day ON sessions(starts_at, status);
CREATE INDEX ix_enrolled_session ON enrollments(session_id);

-- SQLite serializes writers. Check duplicate first to match the Activity diagram.
CREATE TRIGGER enroll_gate BEFORE INSERT ON enrollments BEGIN
    SELECT RAISE(ABORT,'already_enrolled') WHERE EXISTS (
        SELECT 1 FROM enrollments
        WHERE player_id=NEW.player_id AND session_id=NEW.session_id);
    SELECT RAISE(ABORT,'session_closed') WHERE NOT EXISTS (
        SELECT 1 FROM sessions WHERE id=NEW.session_id AND status='open');
    SELECT RAISE(ABORT,'session_full') WHERE
        (SELECT COUNT(*) FROM enrollments WHERE session_id=NEW.session_id) >=
        (SELECT capacity FROM sessions WHERE id=NEW.session_id);
END;

CREATE TRIGGER enrollment_identity BEFORE UPDATE OF player_id,session_id ON enrollments
WHEN NEW.player_id<>OLD.player_id OR NEW.session_id<>OLD.session_id
BEGIN
    SELECT RAISE(ABORT,'create_new_enrollment');
END;

CREATE TRIGGER preserve_capacity BEFORE UPDATE OF capacity ON sessions
WHEN NEW.capacity < (SELECT COUNT(*) FROM enrollments WHERE session_id=OLD.id)
BEGIN
    SELECT RAISE(ABORT,'capacity_below_enrolled');
END;

INSERT INTO teams (id, name, age_group) VALUES
    (1, 'Falcon', 'U18'),
    (2, 'Orda', 'U16'),
    (3, 'Jastar', 'U17'),
    (4, 'Tulpar', 'U19'),
    (5, 'Asu', 'U18');

INSERT INTO players (id, team_id, name, email) VALUES
    (1, 1, 'Demo player 1', 'player1@example.invalid'),
    (2, 2, 'Demo player 2', 'player2@example.invalid'),
    (3, 3, 'Demo player 3', 'player3@example.invalid'),
    (4, 4, 'Demo player 4', 'player4@example.invalid'),
    (5, 5, 'Demo player 5', 'player5@example.invalid');

INSERT INTO coaches (id, name, license_level) VALUES
    (1, 'Demo coach 1', 'A'),
    (2, 'Demo coach 2', 'B'),
    (3, 'Demo coach 3', 'C'),
    (4, 'Demo coach 4', 'B'),
    (5, 'Demo coach 5', 'C');

INSERT INTO pitches (id, name, surface) VALUES
    (1, 'North', 'grass'),
    (2, 'Arena', 'artificial'),
    (3, 'East', 'grass'),
    (4, 'Junior', 'artificial'),
    (5, 'Indoor', 'rubber');

INSERT INTO drills (id, name, focus) VALUES
    (1, 'Short passing', 'technique'),
    (2, 'Finishing', 'attack'),
    (3, 'Sprint', 'fitness'),
    (4, 'Pressing', 'defense'),
    (5, 'Warm-up', 'mobility');

INSERT INTO sessions (id, coach_id, pitch_id, starts_at, duration_min, capacity, status) VALUES
    (1, 1, 1, '2026-12-08 17:00:00', 75, 8, 'open'),
    (2, 2, 2, '2026-12-08 19:00:00', 60, 1, 'open'),
    (3, 3, 3, '2026-12-09 18:00:00', 75, 10, 'open'),
    (4, 4, 4, '2026-12-10 17:00:00', 90, 6, 'closed'),
    (5, 5, 5, '2026-12-11 18:30:00', 60, 5, 'open');

INSERT INTO session_drills (session_id, drill_id, sequence_no) VALUES
    (1, 1, 1),
    (1, 5, 2),
    (2, 1, 1),
    (2, 2, 2),
    (3, 3, 1),
    (4, 4, 1),
    (5, 5, 1);

INSERT INTO enrollments (id, player_id, session_id, registered_at) VALUES
    (1, 2, 1, '2026-12-03 07:00:00'),
    (2, 3, 2, '2026-12-03 07:01:00'),
    (3, 1, 3, '2026-12-03 07:02:00'),
    (4, 4, 3, '2026-12-03 07:03:00'),
    (5, 5, 5, '2026-12-03 07:04:00');

COMMIT;
