-- Optional Free-Tier Supabase PostgreSQL Schema for "رفيق القرآن"
-- Apply this script in your Supabase SQL Editor ONLY if you want cloud sync across devices.
-- The Android app works 100% offline using local SQLite even without Supabase.
-- IMPORTANT: Never place the Supabase service_role key inside the Android app.
-- Use only the Project URL and the public anon key (protected by Row Level Security below).

CREATE TABLE IF NOT EXISTS users (
  id TEXT PRIMARY KEY,
  username TEXT NOT NULL UNIQUE,
  email TEXT,
  full_name TEXT NOT NULL,
  phone TEXT,
  password_hash TEXT NOT NULL,
  password_salt TEXT NOT NULL,
  role TEXT NOT NULL CHECK (role IN ('admin','teacher','parent')),
  is_active INTEGER NOT NULL DEFAULT 1,
  created_at TIMESTAMPTZ NOT NULL,
  updated_at TIMESTAMPTZ NOT NULL,
  last_login_at TIMESTAMPTZ
);

CREATE TABLE IF NOT EXISTS teachers (
  id TEXT PRIMARY KEY,
  user_id TEXT NOT NULL UNIQUE REFERENCES users(id),
  full_name TEXT NOT NULL,
  phone TEXT,
  email TEXT,
  specialization TEXT,
  can_add_students INTEGER NOT NULL DEFAULT 1,
  notes TEXT,
  is_active INTEGER NOT NULL DEFAULT 1,
  created_by TEXT,
  created_at TIMESTAMPTZ NOT NULL,
  updated_at TIMESTAMPTZ NOT NULL
);

CREATE TABLE IF NOT EXISTS parents (
  id TEXT PRIMARY KEY,
  user_id TEXT REFERENCES users(id),
  full_name TEXT NOT NULL,
  phone TEXT NOT NULL,
  notes TEXT,
  is_active INTEGER NOT NULL DEFAULT 1,
  created_by TEXT,
  created_at TIMESTAMPTZ NOT NULL,
  updated_at TIMESTAMPTZ NOT NULL
);

CREATE TABLE IF NOT EXISTS groups (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  code TEXT NOT NULL UNIQUE,
  teacher_id TEXT NOT NULL REFERENCES teachers(id),
  group_type TEXT NOT NULL CHECK (group_type IN ('child','adult')),
  education_level TEXT,
  days_of_week_json TEXT NOT NULL,
  start_time TEXT NOT NULL,
  end_time TEXT NOT NULL,
  duration_minutes INTEGER NOT NULL DEFAULT 60,
  meeting_link TEXT,
  status TEXT NOT NULL DEFAULT 'active' CHECK (status IN ('active','paused','archived')),
  notes TEXT,
  created_by TEXT,
  created_at TIMESTAMPTZ NOT NULL,
  updated_at TIMESTAMPTZ NOT NULL
);

CREATE TABLE IF NOT EXISTS students (
  id TEXT PRIMARY KEY,
  full_name TEXT NOT NULL,
  photo_path TEXT,
  age INTEGER NOT NULL DEFAULT 0,
  phone TEXT,
  parent_id TEXT REFERENCES parents(id),
  parent_name TEXT,
  parent_phone TEXT,
  student_type TEXT NOT NULL CHECK (student_type IN ('child','adult')),
  current_teacher_id TEXT REFERENCES teachers(id),
  current_group_id TEXT REFERENCES groups(id),
  join_date DATE NOT NULL,
  memorization_level TEXT NOT NULL,
  tajweed_level TEXT NOT NULL,
  last_surah_number INTEGER,
  last_ayah_number INTEGER,
  memorized_ayahs_count INTEGER NOT NULL DEFAULT 0,
  notes TEXT,
  is_active INTEGER NOT NULL DEFAULT 1,
  created_by TEXT,
  created_at TIMESTAMPTZ NOT NULL,
  updated_at TIMESTAMPTZ NOT NULL
);

CREATE TABLE IF NOT EXISTS parentstudents (
  id TEXT PRIMARY KEY,
  parent_id TEXT NOT NULL REFERENCES parents(id),
  student_id TEXT NOT NULL REFERENCES students(id),
  relationship TEXT,
  created_at TIMESTAMPTZ NOT NULL,
  UNIQUE (parent_id, student_id)
);

CREATE TABLE IF NOT EXISTS parentcontactlogs (
  id TEXT PRIMARY KEY,
  parent_id TEXT,
  student_id TEXT,
  teacher_id TEXT,
  channel TEXT NOT NULL,
  message_type TEXT NOT NULL,
  message_preview TEXT NOT NULL,
  confirmed_status TEXT NOT NULL,
  created_at TIMESTAMPTZ NOT NULL
);

CREATE TABLE IF NOT EXISTS groupstudents (
  id TEXT PRIMARY KEY,
  group_id TEXT NOT NULL REFERENCES groups(id),
  student_id TEXT NOT NULL REFERENCES students(id),
  teacher_id TEXT NOT NULL REFERENCES teachers(id),
  joined_at DATE NOT NULL,
  left_at DATE,
  status TEXT NOT NULL CHECK (status IN ('active','transferred','withdrawn')),
  transfer_reason TEXT,
  created_by TEXT,
  created_at TIMESTAMPTZ NOT NULL,
  updated_at TIMESTAMPTZ NOT NULL
);

CREATE TABLE IF NOT EXISTS sessions (
  id TEXT PRIMARY KEY,
  group_id TEXT NOT NULL REFERENCES groups(id),
  teacher_id TEXT NOT NULL REFERENCES teachers(id),
  title TEXT,
  session_date DATE NOT NULL,
  start_time TEXT NOT NULL,
  end_time TEXT NOT NULL,
  duration_minutes INTEGER NOT NULL DEFAULT 60,
  timezone TEXT NOT NULL DEFAULT 'Africa/Cairo',
  is_exceptional INTEGER NOT NULL DEFAULT 0,
  is_rescheduled INTEGER NOT NULL DEFAULT 0,
  status TEXT NOT NULL DEFAULT 'scheduled',
  meeting_link TEXT,
  notes TEXT,
  created_by TEXT,
  created_at TIMESTAMPTZ NOT NULL,
  updated_at TIMESTAMPTZ NOT NULL
);

CREATE TABLE IF NOT EXISTS attendance (
  id TEXT PRIMARY KEY,
  session_id TEXT NOT NULL REFERENCES sessions(id),
  group_id TEXT NOT NULL REFERENCES groups(id),
  student_id TEXT NOT NULL REFERENCES students(id),
  teacher_id TEXT NOT NULL REFERENCES teachers(id),
  status TEXT NOT NULL,
  note TEXT,
  attendance_date DATE NOT NULL,
  created_by TEXT,
  created_at TIMESTAMPTZ NOT NULL,
  updated_at TIMESTAMPTZ NOT NULL,
  UNIQUE (session_id, student_id)
);

CREATE TABLE IF NOT EXISTS memorizationrecords (
  id TEXT PRIMARY KEY,
  student_id TEXT NOT NULL REFERENCES students(id),
  teacher_id TEXT NOT NULL REFERENCES teachers(id),
  group_id TEXT NOT NULL REFERENCES groups(id),
  session_id TEXT REFERENCES sessions(id),
  surah_number INTEGER NOT NULL CHECK (surah_number BETWEEN 1 AND 114),
  ayah_from INTEGER NOT NULL,
  ayah_to INTEGER NOT NULL,
  ayah_count INTEGER NOT NULL,
  record_date DATE NOT NULL,
  score DOUBLE PRECISION NOT NULL DEFAULT 0,
  mistakes_count INTEGER NOT NULL DEFAULT 0,
  mastery_level TEXT NOT NULL,
  notes TEXT,
  created_by TEXT,
  created_at TIMESTAMPTZ NOT NULL,
  updated_at TIMESTAMPTZ NOT NULL
);

CREATE TABLE IF NOT EXISTS revisionrecords (
  id TEXT PRIMARY KEY,
  student_id TEXT NOT NULL REFERENCES students(id),
  teacher_id TEXT NOT NULL REFERENCES teachers(id),
  group_id TEXT NOT NULL REFERENCES groups(id),
  session_id TEXT REFERENCES sessions(id),
  surah_number INTEGER NOT NULL CHECK (surah_number BETWEEN 1 AND 114),
  ayah_from INTEGER NOT NULL,
  ayah_to INTEGER NOT NULL,
  ayah_count INTEGER NOT NULL,
  record_date DATE NOT NULL,
  score DOUBLE PRECISION NOT NULL DEFAULT 0,
  weak_points TEXT,
  parts_to_repeat TEXT,
  needs_intensive_review INTEGER NOT NULL DEFAULT 0,
  notes TEXT,
  created_by TEXT,
  created_at TIMESTAMPTZ NOT NULL,
  updated_at TIMESTAMPTZ NOT NULL
);

CREATE TABLE IF NOT EXISTS tajweedassessments (
  id TEXT PRIMARY KEY,
  student_id TEXT NOT NULL REFERENCES students(id),
  teacher_id TEXT NOT NULL REFERENCES teachers(id),
  group_id TEXT NOT NULL REFERENCES groups(id),
  session_id TEXT REFERENCES sessions(id),
  assessment_date DATE NOT NULL,
  memorization_quality INTEGER NOT NULL,
  revision_mastery INTEGER NOT NULL,
  tajweed_rules INTEGER NOT NULL,
  articulation_points INTEGER NOT NULL,
  focus INTEGER NOT NULL,
  commitment INTEGER NOT NULL,
  interaction INTEGER NOT NULL,
  average_score DOUBLE PRECISION NOT NULL,
  notes TEXT,
  created_by TEXT,
  created_at TIMESTAMPTZ NOT NULL,
  updated_at TIMESTAMPTZ NOT NULL
);

CREATE TABLE IF NOT EXISTS assignments (
  id TEXT PRIMARY KEY,
  title TEXT NOT NULL,
  details TEXT,
  assignment_type TEXT NOT NULL,
  scope TEXT NOT NULL,
  student_id TEXT REFERENCES students(id),
  group_id TEXT REFERENCES groups(id),
  teacher_id TEXT NOT NULL REFERENCES teachers(id),
  assigned_date DATE NOT NULL,
  due_date DATE NOT NULL,
  status TEXT NOT NULL,
  notes TEXT,
  created_by TEXT,
  created_at TIMESTAMPTZ NOT NULL,
  updated_at TIMESTAMPTZ NOT NULL
);

CREATE TABLE IF NOT EXISTS assignmentsubmissions (
  id TEXT PRIMARY KEY,
  assignment_id TEXT NOT NULL REFERENCES assignments(id),
  student_id TEXT NOT NULL REFERENCES students(id),
  status TEXT NOT NULL,
  submitted_at TIMESTAMPTZ,
  teacher_note TEXT,
  created_by TEXT,
  created_at TIMESTAMPTZ NOT NULL,
  updated_at TIMESTAMPTZ NOT NULL,
  UNIQUE (assignment_id, student_id)
);

CREATE TABLE IF NOT EXISTS monthlyreports (
  id TEXT PRIMARY KEY,
  student_id TEXT NOT NULL REFERENCES students(id),
  teacher_id TEXT NOT NULL REFERENCES teachers(id),
  group_id TEXT NOT NULL REFERENCES groups(id),
  report_year INTEGER NOT NULL,
  report_month INTEGER NOT NULL,
  total_sessions INTEGER NOT NULL DEFAULT 0,
  present_count INTEGER NOT NULL DEFAULT 0,
  absent_excused_count INTEGER NOT NULL DEFAULT 0,
  absent_unexcused_count INTEGER NOT NULL DEFAULT 0,
  late_count INTEGER NOT NULL DEFAULT 0,
  commitment_rate DOUBLE PRECISION NOT NULL DEFAULT 0,
  new_mem_ayahs INTEGER NOT NULL DEFAULT 0,
  revision_ayahs INTEGER NOT NULL DEFAULT 0,
  completed_surahs_json TEXT,
  tajweed_level TEXT,
  avg_evaluation DOUBLE PRECISION NOT NULL DEFAULT 0,
  completed_assignments INTEGER NOT NULL DEFAULT 0,
  late_assignments INTEGER NOT NULL DEFAULT 0,
  strengths TEXT,
  improvements TEXT,
  recommendations TEXT,
  is_auto_generated INTEGER NOT NULL DEFAULT 0,
  generated_at TIMESTAMPTZ NOT NULL,
  created_by TEXT,
  created_at TIMESTAMPTZ NOT NULL,
  updated_at TIMESTAMPTZ NOT NULL,
  UNIQUE (student_id, report_year, report_month)
);

CREATE TABLE IF NOT EXISTS notifications (
  id TEXT PRIMARY KEY,
  user_id TEXT,
  title TEXT NOT NULL,
  body TEXT NOT NULL,
  notification_type TEXT NOT NULL,
  related_id TEXT,
  scheduled_at TIMESTAMPTZ NOT NULL,
  is_read INTEGER NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL
);

CREATE TABLE IF NOT EXISTS auditlogs (
  id TEXT PRIMARY KEY,
  user_id TEXT NOT NULL,
  user_role TEXT NOT NULL,
  action TEXT NOT NULL,
  entity_type TEXT NOT NULL,
  entity_id TEXT NOT NULL,
  summary TEXT NOT NULL,
  metadata_json TEXT,
  created_at TIMESTAMPTZ NOT NULL
);

CREATE TABLE IF NOT EXISTS appsettings (
  key TEXT PRIMARY KEY,
  value TEXT NOT NULL,
  updated_at TIMESTAMPTZ NOT NULL,
  updated_by TEXT
);

-- Enable Row Level Security (RLS) on all tables before exposing to production clients.
-- Configure Supabase Auth JWT claims (role, teacher_id, parent_id) when expanding to multi-device cloud sync.
ALTER TABLE users ENABLE ROW LEVEL SECURITY;
ALTER TABLE teachers ENABLE ROW LEVEL SECURITY;
ALTER TABLE parents ENABLE ROW LEVEL SECURITY;
ALTER TABLE groups ENABLE ROW LEVEL SECURITY;
ALTER TABLE students ENABLE ROW LEVEL SECURITY;
ALTER TABLE memorizationrecords ENABLE ROW LEVEL SECURITY;
ALTER TABLE revisionrecords ENABLE ROW LEVEL SECURITY;
ALTER TABLE attendance ENABLE ROW LEVEL SECURITY;
ALTER TABLE tajweedassessments ENABLE ROW LEVEL SECURITY;
ALTER TABLE assignments ENABLE ROW LEVEL SECURITY;
ALTER TABLE monthlyreports ENABLE ROW LEVEL SECURITY;
ALTER TABLE auditlogs ENABLE ROW LEVEL SECURITY;
