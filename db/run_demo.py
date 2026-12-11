"""Run the SQL queries or the reservation scenario against a fresh SQLite database."""
import argparse
from contextlib import closing
from datetime import date
from pathlib import Path
import sqlite3

BASE = Path(__file__).resolve().parent


def load_queries():
    return [
        query.strip()
        for query in (BASE / "queries.sql").read_text(encoding="utf-8").split(";")
        if query.strip()
    ]


def run_queries(db, queries, number, parameters):
    for index, query in enumerate(queries, 1):
        if number is not None and index != number:
            continue
        cursor = db.execute(query, parameters if index == 1 else ())
        print(f"Q{index}: " + " | ".join(column[0] for column in cursor.description))
        for row in cursor:
            print(" | ".join(str(value) for value in row))


def enroll_player(db, player_id, session_id):
    with db:
        db.execute("BEGIN IMMEDIATE")
        cursor = db.execute(
            "INSERT INTO enrollments(player_id, session_id) VALUES (?, ?)",
            (player_id, session_id),
        )
        return cursor.lastrowid


def show_rejection(db, player_id, session_id, reason):
    try:
        enroll_player(db, player_id, session_id)
    except sqlite3.IntegrityError as error:
        if str(error) != reason:
            raise
        print(f"   Жазылу қабылданбады: {reason}")
    else:
        raise RuntimeError(f"Expected SQLite to reject the enrollment: {reason}")


def run_enrollment_demo(db, availability_query):
    parameters = {"day": "2026-12-08"}
    arena_id = 2

    def show_arena_capacity():
        arena = next(row for row in db.execute(availability_query, parameters) if row[0] == arena_id)
        print(f"   Arena, 19:00 — бос орын: {arena[4]}")

    print("TOUCHLINE · SQLite · 08.12.2026")
    print("1. Жаттығу кестесін тексеру (SELECT)")
    show_arena_capacity()

    print("2. Орын толғанда 1-ойыншы жазылуға тырысады")
    show_rejection(db, 1, arena_id, "session_full")

    with db:
        db.execute("DELETE FROM enrollments WHERE player_id = ? AND session_id = ?", (3, arena_id))
    print("3. 3-ойыншы жазылуынан бас тартты (DELETE)")
    show_arena_capacity()

    enrollment_id = enroll_player(db, 1, arena_id)
    print(f"4. Бос орынға 1-ойыншы жазылды (INSERT): №{enrollment_id}")
    show_arena_capacity()

    print("5. Сол ойыншы қайта жазылуға тырысады")
    show_rejection(db, 1, arena_id, "already_enrolled")


def main():
    queries = load_queries()
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--database", default=":memory:", help="New DB path (default: in-memory)")
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--query", type=int, choices=range(1, len(queries) + 1), help="Run one SQL query")
    mode.add_argument("--booking-demo", action="store_true", help="Run the write scenario in memory")
    parser.add_argument("--day", type=date.fromisoformat, metavar="YYYY-MM-DD", help="Local date for Q1")
    args = parser.parse_args()

    if args.day is not None and (args.booking_demo or args.query not in (None, 1)):
        parser.error("--day applies only to Q1")
    if args.booking_demo and args.database != ":memory:":
        parser.error("--booking-demo uses an in-memory database")
    if args.database != ":memory:":
        try:
            Path(args.database).touch(exist_ok=False)
        except OSError as error:
            parser.error(f"Cannot create a new database file: {error}")

    parameters = {"day": args.day.isoformat() if args.day is not None else None}
    with closing(sqlite3.connect(args.database)) as db:
        db.executescript((BASE / "schema.sql").read_text(encoding="utf-8"))
        if args.booking_demo:
            run_enrollment_demo(db, queries[0])
        else:
            run_queries(db, queries, args.query, parameters)


if __name__ == "__main__":
    main()
