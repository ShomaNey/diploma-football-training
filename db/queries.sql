-- Q1. Прецедент: Таңдалған күндегі ашық жаттығулар және бос орын.
WITH requested(day) AS (VALUES (COALESCE(:day, '2026-12-08')))
SELECT s.id, s.starts_at, c.name AS coach, p.name AS pitch,
       s.capacity-COUNT(e.id) AS free_places
FROM sessions s
JOIN coaches c ON c.id=s.coach_id
JOIN pitches p ON p.id=s.pitch_id
LEFT JOIN enrollments e ON e.session_id=s.id
CROSS JOIN requested
WHERE s.status='open' AND s.starts_at >= requested.day
  AND s.starts_at < date(requested.day, '+1 day')
GROUP BY s.id ORDER BY s.starts_at;

-- Q2. Прецедент: Спортшының жазылуларын көрсету.
SELECT e.id AS enrollment_no,s.starts_at,p.name AS pitch,c.name AS coach
FROM enrollments e
JOIN sessions s ON s.id=e.session_id
JOIN pitches p ON p.id=s.pitch_id
JOIN coaches c ON c.id=s.coach_id
WHERE e.player_id=1 ORDER BY s.starts_at;

-- Q3. Прецедент: Жаттықтырушының қатысушылар тізімі.
SELECT p.name,t.name AS team
FROM enrollments e JOIN players p ON p.id=e.player_id
JOIN teams t ON t.id=p.team_id
WHERE e.session_id=3 ORDER BY p.name;

-- Q4. Прецедент: Жаттығу жоспарын реттік нөмірмен көру.
SELECT sd.sequence_no,d.name,d.focus
FROM session_drills sd JOIN drills d ON d.id=sd.drill_id
WHERE sd.session_id=1 ORDER BY sd.sequence_no;

-- Q5. Прецедент: Кесте бойынша жаттықтырушылар жүктемесі.
SELECT c.name,COUNT(s.id) AS open_sessions
FROM coaches c LEFT JOIN sessions s ON s.coach_id=c.id AND s.status='open'
GROUP BY c.id ORDER BY c.id;

-- Q6. Прецедент: Қайталанатын жазылудың барын тексеру.
SELECT id AS existing_enrollment FROM enrollments WHERE player_id=1 AND session_id=3;
