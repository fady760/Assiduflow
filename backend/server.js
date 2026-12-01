const http = require('http');
const fs = require('fs');
const path = require('path');
const mysql = require('mysql2/promise');

const PORT = 3001;
const DB_CONFIG = {
  host: '127.0.0.1',
  port: 3306,
  user: 'root',
  password: 'root',
  multipleStatements: true,
};

let pool;
let stateVersion = 1;
function bumpVersion() {
  stateVersion++;
}

async function initDb() {
  const conn = await mysql.createConnection(DB_CONFIG);
  const schema = fs.readFileSync(path.join(__dirname, 'schema.sql'), 'utf8');
  await conn.query(schema);
  await conn.end();

  pool = mysql.createPool({
    ...DB_CONFIG,
    database: 'assiduflow',
    waitForConnections: true,
    connectionLimit: 10,
  });

  const [cols] = await pool.query("SHOW COLUMNS FROM users LIKE 'password'");
  if (cols.length === 0) {
    await pool.query(
      "ALTER TABLE users ADD COLUMN password VARCHAR(120) NOT NULL DEFAULT '123456'"
    );
  }
  console.log('MySQL connected and schema ready (database: assiduflow).');
}

function sendJson(res, status, data) {
  res.writeHead(status, {
    'Content-Type': 'application/json; charset=utf-8',
    'Access-Control-Allow-Origin': '*',
    'Access-Control-Allow-Methods': 'GET, POST, PUT, DELETE, OPTIONS',
    'Access-Control-Allow-Headers': 'Content-Type',
  });
  res.end(JSON.stringify(data));
}

function readBody(req) {
  return new Promise((resolve, reject) => {
    let raw = '';
    req.on('data', (chunk) => (raw += chunk));
    req.on('end', () => {
      try {
        resolve(raw ? JSON.parse(raw) : {});
      } catch (e) {
        reject(e);
      }
    });
    req.on('error', reject);
  });
}

function genId(prefix) {
  return `${prefix}_${Date.now()}_${Math.floor(Math.random() * 1000)}`;
}

async function addAudit(actor, action, detail) {
  await pool.execute(
    'INSERT INTO audit_logs (id, actor, action, detail, timestamp) VALUES (?, ?, ?, ?, NOW())',
    [genId('au'), actor || 'System', action, detail]
  );
}

async function handleRequest(req, res) {
  if (req.method === 'OPTIONS') {
    return sendJson(res, 204, {});
  }

  const url = new URL(req.url, `http://${req.headers.host}`);
  const p = url.pathname;

  try {
    if (req.method === 'GET' && p === '/api/health') {
      return sendJson(res, 200, { ok: true, db: 'mysql', database: 'assiduflow', version: stateVersion });
    }

    if (req.method === 'GET' && p === '/api/version') {
      return sendJson(res, 200, { version: stateVersion });
    }

    if (req.method === 'POST' && p === '/api/auth/login') {
      const b = await readBody(req);
      const email = (b.email || '').trim();
      const password = b.password || '';
      if (!email || !password) {
        return sendJson(res, 400, { error: 'Email and password are required' });
      }
      const [rows] = await pool.query(
        'SELECT id, name, email, role, group_id FROM users WHERE LOWER(email) = LOWER(?) AND password = ? LIMIT 1',
        [email, password]
      );
      if (rows.length === 0) {
        return sendJson(res, 401, { error: 'Invalid email or password' });
      }
      return sendJson(res, 200, { user: rows[0] });
    }

    if (req.method === 'POST' && p === '/api/auth/register') {
      const b = await readBody(req);
      const name = (b.name || '').trim();
      const email = (b.email || '').trim().toLowerCase();
      const password = b.password || '';
      const role = ['student', 'teacher', 'director'].includes(b.role)
        ? b.role
        : 'student';
      const groupId = role === 'student' ? ((b.groupId || 'CS-2A').trim() || 'CS-2A') : null;

      if (!name || !email || password.length < 4) {
        return sendJson(res, 400, {
          error: 'Name, email, and password (4+ chars) are required',
        });
      }

      const [existing] = await pool.query(
        'SELECT id FROM users WHERE LOWER(email) = LOWER(?) LIMIT 1',
        [email]
      );
      if (existing.length > 0) {
        return sendJson(res, 409, { error: 'Email already registered' });
      }

      const prefix = role === 'student' ? 's' : role === 'teacher' ? 't' : 'd';
      const id = genId(prefix);
      await pool.execute(
        'INSERT INTO users (id, name, email, role, group_id, password) VALUES (?, ?, ?, ?, ?, ?)',
        [id, name, email, role, groupId, password]
      );
      await addAudit(name, 'Registered', `New ${role} account created`);
      bumpVersion();

      return sendJson(res, 200, {
        user: { id, name, email, role, group_id: groupId },
      });
    }

    if (req.method === 'GET' && p === '/api/state') {
      const [users] = await pool.query('SELECT id, name, email, role, group_id FROM users');
      const [courses] = await pool.query('SELECT id, name, teacher_id, color FROM courses');
      const [sessions] = await pool.query('SELECT id, course_id, room, day_of_week, start_time, end_time FROM sessions ORDER BY day_of_week, start_time');
      const [attendance] = await pool.query('SELECT id, student_id, session_id, status, declared_by, validated, date FROM attendance');
      const [claims] = await pool.query('SELECT id, student_id, session_id, reason, status, created_at FROM claims');
      const [badges] = await pool.query('SELECT id, student_id, session_id, emoji, label, is_positive, timestamp FROM badges');
      const [rulesRows] = await pool.query('SELECT min_attendance_rate, max_absences, late_grace_minutes, allow_self_declaration FROM institution_rules WHERE id = 1');
      const [auditLogs] = await pool.query('SELECT id, actor, action, detail, timestamp FROM audit_logs ORDER BY timestamp DESC LIMIT 100');
      const [qrRows] = await pool.query('SELECT session_id, pin, expires_at, checked_in_student_ids FROM qr_sessions WHERE id = 1');

      const qr = qrRows[0]
        ? {
            session_id: qrRows[0].session_id,
            pin: qrRows[0].pin,
            expires_at: qrRows[0].expires_at,
            checked_in_student_ids: (() => {
              try {
                return JSON.parse(qrRows[0].checked_in_student_ids || '[]');
              } catch (_) {
                return [];
              }
            })(),
          }
        : null;

      return sendJson(res, 200, {
        version: stateVersion,
        users,
        courses,
        sessions,
        attendance,
        claims,
        badges,
        rules: rulesRows[0] || {
          min_attendance_rate: 75,
          max_absences: 4,
          late_grace_minutes: 15,
          allow_self_declaration: 1,
        },
        auditLogs,
        qrSession: qr,
      });
    }

    if (req.method === 'POST' && p === '/api/attendance') {
      const b = await readBody(req);
      const id = b.id || genId('a');
      await pool.execute(
        `INSERT INTO attendance (id, student_id, session_id, status, declared_by, validated, date)
         VALUES (?, ?, ?, ?, ?, ?, NOW())
         ON DUPLICATE KEY UPDATE status = VALUES(status), declared_by = VALUES(declared_by), validated = VALUES(validated), date = NOW()`,
        [id, b.studentId, b.sessionId, b.status, b.declaredBy || 'teacher', b.validated ? 1 : 0]
      );
      if (b.auditAction && b.auditDetail) {
        await addAudit(b.actor, b.auditAction, b.auditDetail);
      }
      bumpVersion();
      return sendJson(res, 200, { ok: true, version: stateVersion });
    }

    if (req.method === 'POST' && p === '/api/attendance/validate') {
      const b = await readBody(req);
      if (b.status) {
        await pool.execute('UPDATE attendance SET status = ?, validated = 1 WHERE id = ?', [b.status, b.id]);
      } else {
        await pool.execute('UPDATE attendance SET validated = 1 WHERE id = ?', [b.id]);
      }
      if (b.auditDetail) {
        await addAudit(b.actor, b.status ? 'Corrected & Validated' : 'Validated', b.auditDetail);
      }
      bumpVersion();
      return sendJson(res, 200, { ok: true, version: stateVersion });
    }

    if (req.method === 'POST' && p === '/api/claims') {
      const b = await readBody(req);
      await pool.execute(
        'INSERT INTO claims (id, student_id, session_id, reason, status, created_at) VALUES (?, ?, ?, ?, ?, NOW())',
        [b.id || genId('cl'), b.studentId, b.sessionId, b.reason, 'pending']
      );
      if (b.auditDetail) {
        await addAudit(b.actor, 'Claim Submitted', b.auditDetail);
      }
      bumpVersion();
      return sendJson(res, 200, { ok: true, version: stateVersion });
    }

    if (req.method === 'POST' && p === '/api/claims/resolve') {
      const b = await readBody(req);
      await pool.execute('UPDATE claims SET status = ? WHERE id = ?', [b.status, b.id]);
      if (b.status === 'approved' && b.studentId && b.sessionId) {
        await pool.execute(
          `INSERT INTO attendance (id, student_id, session_id, status, declared_by, validated, date)
           VALUES (?, ?, ?, 'excused', 'teacher', 1, NOW())
           ON DUPLICATE KEY UPDATE status = 'excused', validated = 1`,
          [genId('a'), b.studentId, b.sessionId]
        );
      }
      if (b.auditDetail) {
        await addAudit(b.actor, `Claim ${b.status}`, b.auditDetail);
      }
      bumpVersion();
      return sendJson(res, 200, { ok: true, version: stateVersion });
    }

    if (req.method === 'POST' && p === '/api/badges') {
      const b = await readBody(req);
      await pool.execute(
        'INSERT INTO badges (id, student_id, session_id, emoji, label, is_positive, timestamp) VALUES (?, ?, ?, ?, ?, ?, NOW())',
        [b.id || genId('b'), b.studentId, b.sessionId, b.emoji, b.label, b.isPositive ? 1 : 0]
      );
      if (b.auditDetail) {
        await addAudit(b.actor, 'Badge Awarded', b.auditDetail);
      }
      bumpVersion();
      return sendJson(res, 200, { ok: true, version: stateVersion });
    }

    if (req.method === 'DELETE' && p.startsWith('/api/badges/')) {
      const id = decodeURIComponent(p.replace('/api/badges/', ''));
      await pool.execute('DELETE FROM badges WHERE id = ?', [id]);
      bumpVersion();
      return sendJson(res, 200, { ok: true, version: stateVersion });
    }

    if (req.method === 'PUT' && p === '/api/rules') {
      const b = await readBody(req);
      await pool.execute(
        `UPDATE institution_rules
         SET min_attendance_rate = ?, max_absences = ?, late_grace_minutes = ?, allow_self_declaration = ?
         WHERE id = 1`,
        [b.minAttendanceRate, b.maxAbsences, b.lateGraceMinutes, b.allowSelfDeclaration ? 1 : 0]
      );
      await addAudit(
        b.actor || 'Director',
        'Rules Updated',
        `Min ${Math.round(b.minAttendanceRate)}% • Max ${b.maxAbsences} abs • Self-declare: ${b.allowSelfDeclaration ? 'ON' : 'OFF'}`
      );
      bumpVersion();
      return sendJson(res, 200, { ok: true, version: stateVersion });
    }

    if (req.method === 'POST' && p === '/api/qr/start') {
      const b = await readBody(req);
      await pool.execute(
        'UPDATE qr_sessions SET session_id = ?, pin = ?, expires_at = DATE_ADD(NOW(), INTERVAL 5 MINUTE), checked_in_student_ids = ? WHERE id = 1',
        [b.sessionId, b.pin, '[]']
      );
      if (b.auditDetail) {
        await addAudit(b.actor, 'QR Started', b.auditDetail);
      }
      bumpVersion();
      return sendJson(res, 200, { ok: true, version: stateVersion });
    }

    if (req.method === 'POST' && p === '/api/qr/stop') {
      await pool.execute(
        'UPDATE qr_sessions SET session_id = NULL, pin = NULL, expires_at = NULL, checked_in_student_ids = ? WHERE id = 1',
        ['[]']
      );
      bumpVersion();
      return sendJson(res, 200, { ok: true, version: stateVersion });
    }

    if (req.method === 'POST' && p === '/api/qr/checkin') {
      const b = await readBody(req);
      await pool.execute(
        `INSERT INTO attendance (id, student_id, session_id, status, declared_by, validated, date)
         VALUES (?, ?, ?, 'present', 'qr', 1, NOW())
         ON DUPLICATE KEY UPDATE status = 'present', declared_by = 'qr', validated = 1, date = NOW()`,
        [genId('a'), b.studentId, b.sessionId]
      );
      const [rows] = await pool.query('SELECT checked_in_student_ids FROM qr_sessions WHERE id = 1');
      let ids = [];
      try {
        ids = JSON.parse(rows[0]?.checked_in_student_ids || '[]');
      } catch (_) {}
      if (!ids.includes(b.studentId)) ids.push(b.studentId);
      await pool.execute('UPDATE qr_sessions SET checked_in_student_ids = ? WHERE id = 1', [JSON.stringify(ids)]);
      if (b.auditDetail) {
        await addAudit(b.actor, 'QR Check-In', b.auditDetail);
      }
      bumpVersion();
      return sendJson(res, 200, { ok: true, version: stateVersion });
    }

    return sendJson(res, 404, { error: 'Not found' });
  } catch (err) {
    console.error(err);
    return sendJson(res, 500, { error: err.message });
  }
}

initDb()
  .then(() => {
    http.createServer(handleRequest).listen(PORT, '0.0.0.0', () => {
      console.log(`AssiduFlow MySQL API listening at http://localhost:${PORT}`);
    });
  })
  .catch((err) => {
    console.error('Failed to start MySQL API:', err);
    process.exit(1);
  });
