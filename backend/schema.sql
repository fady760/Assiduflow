CREATE DATABASE IF NOT EXISTS assiduflow CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE assiduflow;

CREATE TABLE IF NOT EXISTS users (
  id VARCHAR(32) PRIMARY KEY,
  name VARCHAR(120) NOT NULL,
  email VARCHAR(160) NOT NULL UNIQUE,
  role ENUM('student', 'teacher', 'director') NOT NULL,
  group_id VARCHAR(32) NULL,
  password VARCHAR(120) NOT NULL DEFAULT '123456'
);

CREATE TABLE IF NOT EXISTS courses (
  id VARCHAR(32) PRIMARY KEY,
  name VARCHAR(120) NOT NULL,
  teacher_id VARCHAR(32) NOT NULL,
  color VARCHAR(16) NOT NULL,
  FOREIGN KEY (teacher_id) REFERENCES users(id)
);

CREATE TABLE IF NOT EXISTS sessions (
  id VARCHAR(32) PRIMARY KEY,
  course_id VARCHAR(32) NOT NULL,
  room VARCHAR(64) NOT NULL,
  day_of_week TINYINT NOT NULL,
  start_time VARCHAR(10) NOT NULL,
  end_time VARCHAR(10) NOT NULL,
  FOREIGN KEY (course_id) REFERENCES courses(id)
);

CREATE TABLE IF NOT EXISTS attendance (
  id VARCHAR(32) PRIMARY KEY,
  student_id VARCHAR(32) NOT NULL,
  session_id VARCHAR(32) NOT NULL,
  status ENUM('present', 'absent', 'late_', 'excused') NOT NULL,
  declared_by VARCHAR(20) NOT NULL DEFAULT 'teacher',
  validated TINYINT(1) NOT NULL DEFAULT 1,
  date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uniq_student_session (student_id, session_id),
  FOREIGN KEY (student_id) REFERENCES users(id),
  FOREIGN KEY (session_id) REFERENCES sessions(id)
);

CREATE TABLE IF NOT EXISTS claims (
  id VARCHAR(32) PRIMARY KEY,
  student_id VARCHAR(32) NOT NULL,
  session_id VARCHAR(32) NOT NULL,
  reason TEXT NOT NULL,
  status ENUM('pending', 'approved', 'rejected', 'escalated') NOT NULL DEFAULT 'pending',
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (student_id) REFERENCES users(id),
  FOREIGN KEY (session_id) REFERENCES sessions(id)
);

CREATE TABLE IF NOT EXISTS badges (
  id VARCHAR(32) PRIMARY KEY,
  student_id VARCHAR(32) NOT NULL,
  session_id VARCHAR(32) NOT NULL,
  emoji VARCHAR(16) NOT NULL,
  label VARCHAR(64) NOT NULL,
  is_positive TINYINT(1) NOT NULL DEFAULT 1,
  timestamp DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (student_id) REFERENCES users(id),
  FOREIGN KEY (session_id) REFERENCES sessions(id)
);

CREATE TABLE IF NOT EXISTS institution_rules (
  id INT PRIMARY KEY DEFAULT 1,
  min_attendance_rate DOUBLE NOT NULL DEFAULT 75.0,
  max_absences INT NOT NULL DEFAULT 4,
  late_grace_minutes INT NOT NULL DEFAULT 15,
  allow_self_declaration TINYINT(1) NOT NULL DEFAULT 1
);

CREATE TABLE IF NOT EXISTS audit_logs (
  id VARCHAR(32) PRIMARY KEY,
  actor VARCHAR(120) NOT NULL,
  action VARCHAR(80) NOT NULL,
  detail TEXT NOT NULL,
  timestamp DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS qr_sessions (
  id INT PRIMARY KEY DEFAULT 1,
  session_id VARCHAR(32) NULL,
  pin VARCHAR(10) NULL,
  expires_at DATETIME NULL,
  checked_in_student_ids TEXT NOT NULL
);

INSERT IGNORE INTO users (id, name, email, role, group_id) VALUES
  ('s1', 'Youssef Ben Ali', 'youssef.benali@univ.tn', 'student', 'CS-2A'),
  ('s2', 'Salma Trabelsi', 'salma.trabelsi@univ.tn', 'student', 'CS-2A'),
  ('s3', 'Amine Gharbi', 'amine.gharbi@univ.tn', 'student', 'CS-2A'),
  ('s4', 'Nour Khelifi', 'nour.khelifi@univ.tn', 'student', 'CS-2A'),
  ('s5', 'Mehdi Mansour', 'mehdi.mansour@univ.tn', 'student', 'CS-2A'),
  ('t1', 'Prof. Karim Mansouri', 'k.mansouri@univ.tn', 'teacher', NULL),
  ('t2', 'Prof. Nadia Haddad', 'n.haddad@univ.tn', 'teacher', NULL),
  ('d1', 'Dir. Tarek Chaabane', 't.chaabane@univ.tn', 'director', NULL);

INSERT IGNORE INTO courses (id, name, teacher_id, color) VALUES
  ('c1', 'Flutter & Mobile Dev', 't1', '#4F46E5'),
  ('c2', 'Databases & SQL', 't1', '#10B981'),
  ('c3', 'Algorithms & Data Structures', 't2', '#3B82F6'),
  ('c4', 'Web Engineering', 't2', '#8B5CF6'),
  ('c5', 'Computer Networks', 't1', '#F59E0B');

INSERT IGNORE INTO sessions (id, course_id, room, day_of_week, start_time, end_time) VALUES
  ('se1', 'c1', 'Lab M2', 1, '08:30', '10:00'),
  ('se2', 'c2', 'Room B12', 1, '10:15', '11:45'),
  ('se3', 'c3', 'Amphi A', 2, '08:30', '10:00'),
  ('se4', 'c4', 'Lab W1', 2, '14:00', '15:30'),
  ('se5', 'c5', 'Net Lab', 3, '10:15', '11:45'),
  ('se6', 'c1', 'Lab M2', 3, '14:00', '15:30'),
  ('se7', 'c2', 'Room B12', 4, '08:30', '10:00'),
  ('se8', 'c3', 'Amphi A', 4, '10:15', '11:45'),
  ('se9', 'c4', 'Lab W1', 5, '09:00', '10:30'),
  ('se10', 'c5', 'Net Lab', 5, '14:00', '15:30');

INSERT IGNORE INTO attendance (id, student_id, session_id, status, declared_by, validated, date) VALUES
  ('a1', 's1', 'se1', 'present', 'qr', 1, DATE_SUB(NOW(), INTERVAL 6 DAY)),
  ('a2', 's2', 'se1', 'absent', 'teacher', 1, DATE_SUB(NOW(), INTERVAL 6 DAY)),
  ('a3', 's3', 'se1', 'late_', 'student', 0, DATE_SUB(NOW(), INTERVAL 6 DAY)),
  ('a4', 's4', 'se1', 'present', 'qr', 1, DATE_SUB(NOW(), INTERVAL 6 DAY)),
  ('a5', 's5', 'se1', 'present', 'teacher', 1, DATE_SUB(NOW(), INTERVAL 6 DAY)),
  ('a6', 's1', 'se2', 'present', 'student', 0, DATE_SUB(NOW(), INTERVAL 5 DAY)),
  ('a7', 's2', 'se2', 'present', 'teacher', 1, DATE_SUB(NOW(), INTERVAL 5 DAY)),
  ('a8', 's4', 'se2', 'absent', 'teacher', 1, DATE_SUB(NOW(), INTERVAL 5 DAY)),
  ('a9', 's1', 'se3', 'absent', 'teacher', 1, DATE_SUB(NOW(), INTERVAL 4 DAY)),
  ('a10', 's2', 'se3', 'absent', 'teacher', 1, DATE_SUB(NOW(), INTERVAL 4 DAY)),
  ('a11', 's3', 'se3', 'present', 'qr', 1, DATE_SUB(NOW(), INTERVAL 4 DAY));

INSERT IGNORE INTO claims (id, student_id, session_id, reason, status, created_at) VALUES
  ('cl1', 's1', 'se3', 'Medical appointment (certificate ready)', 'pending', DATE_SUB(NOW(), INTERVAL 3 DAY)),
  ('cl2', 's2', 'se1', 'Train delay on Tunis-Sousse line', 'escalated', DATE_SUB(NOW(), INTERVAL 2 DAY)),
  ('cl3', 's4', 'se2', 'Family urgent matter', 'pending', DATE_SUB(NOW(), INTERVAL 1 DAY));

INSERT IGNORE INTO badges (id, student_id, session_id, emoji, label, is_positive, timestamp) VALUES
  ('b1', 's1', 'se1', '⭐', 'Great Work', 1, DATE_SUB(NOW(), INTERVAL 6 DAY)),
  ('b2', 's1', 'se2', '🙋', 'Participation', 1, DATE_SUB(NOW(), INTERVAL 5 DAY)),
  ('b3', 's3', 'se1', '📵', 'Phone Usage', 0, DATE_SUB(NOW(), INTERVAL 6 DAY));

INSERT IGNORE INTO institution_rules (id, min_attendance_rate, max_absences, late_grace_minutes, allow_self_declaration) VALUES
  (1, 75.0, 4, 15, 1);

INSERT IGNORE INTO audit_logs (id, actor, action, detail, timestamp) VALUES
  ('au1', 'Prof. Karim Mansouri', 'QR Session', 'Started QR roll call for Flutter & Mobile Dev', DATE_SUB(NOW(), INTERVAL 6 DAY)),
  ('au2', 'Salma Trabelsi', 'Claim Appealed', 'Escalated Flutter & Mobile Dev absence to Director', DATE_SUB(NOW(), INTERVAL 2 DAY)),
  ('au3', 'Youssef Ben Ali', 'Self-Declared', 'Declared Present for Databases & SQL', DATE_SUB(NOW(), INTERVAL 1 DAY));

INSERT IGNORE INTO qr_sessions (id, session_id, pin, expires_at, checked_in_student_ids) VALUES
  (1, NULL, NULL, NULL, '[]');
