-- Enable UUID generation
CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- ENUMs
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'payment_status') THEN
    CREATE TYPE payment_status AS ENUM ('pending','completed','failed','refunded');
  END IF;
END$$;

-- Profiles: central user table used by Supabase auth (non-destructive)
CREATE TABLE IF NOT EXISTS profiles (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  full_name text NOT NULL,
  email text UNIQUE NOT NULL,
  phone text,
  bio text,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_profiles_email ON profiles(email);

-- Roles and membership levels
CREATE TABLE IF NOT EXISTS roles (
  id serial PRIMARY KEY,
  name text UNIQUE NOT NULL,          -- e.g., admin, organiser, member, guest
  description text
);

INSERT INTO roles(name, description)
  SELECT * FROM (VALUES
    ('admin','Club administrators'),
    ('organiser','Event organisers & leads'),
    ('member','Paid club member'),
    ('guest','Non-member / visitor')
  ) AS t(name,description)
  ON CONFLICT DO NOTHING;

-- Club members: connects profile to membership data
CREATE TABLE IF NOT EXISTS members (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  profile_id uuid REFERENCES profiles(id) ON DELETE CASCADE,
  role_id int REFERENCES roles(id),
  member_since timestamptz DEFAULT now(),
  membership_expires timestamptz,
  active boolean DEFAULT true,
  UNIQUE(profile_id)
);

CREATE INDEX IF NOT EXISTS idx_members_profile ON members(profile_id);

-- Events and workshops
CREATE TABLE IF NOT EXISTS events (
  id serial PRIMARY KEY,
  title text NOT NULL,
  slug text UNIQUE,
  description text,
  event_type text NOT NULL,         -- workshop, competition, meetup
  location text,
  capacity int,
  start_at timestamptz,
  end_at timestamptz,
  created_by uuid REFERENCES profiles(id),
  created_at timestamptz DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_events_start_at ON events(start_at);

-- Registrations for events
CREATE TABLE IF NOT EXISTS registrations (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  event_id int REFERENCES events(id) ON DELETE CASCADE,
  profile_id uuid REFERENCES profiles(id) ON DELETE CASCADE,
  registered_at timestamptz DEFAULT now(),
  status text DEFAULT 'registered',  -- registered, attended, cancelled, no-show
  UNIQUE(event_id, profile_id)
);

-- Teams (for competitions / hackathons)
CREATE TABLE IF NOT EXISTS teams (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name text NOT NULL,
  slug text UNIQUE,
  created_by uuid REFERENCES profiles(id),
  created_at timestamptz DEFAULT now(),
  status text DEFAULT 'active'  -- active, disbanded, archived
);

CREATE INDEX IF NOT EXISTS idx_teams_name ON teams(name);

CREATE TABLE IF NOT EXISTS team_members (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  team_id uuid REFERENCES teams(id) ON DELETE CASCADE,
  profile_id uuid REFERENCES profiles(id) ON DELETE CASCADE,
  role text DEFAULT 'member',  -- leader, member, mentor
  joined_at timestamptz DEFAULT now(),
  UNIQUE(team_id, profile_id)
);

-- Payments, invoices and transactions
CREATE TABLE IF NOT EXISTS invoices (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  invoice_no text UNIQUE NOT NULL,
  profile_id uuid REFERENCES profiles(id),
  description text,
  amount numeric(10,2) NOT NULL CHECK (amount >= 0),
  issued_at timestamptz DEFAULT now(),
  due_at timestamptz,
  paid boolean DEFAULT false
);

CREATE INDEX IF NOT EXISTS idx_invoices_profile ON invoices(profile_id);

CREATE TABLE IF NOT EXISTS payments (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  invoice_id uuid REFERENCES invoices(id) ON DELETE SET NULL,
  profile_id uuid REFERENCES profiles(id),
  amount numeric(10,2) NOT NULL CHECK (amount >= 0),
  currency text DEFAULT 'INR',
  provider text,                       -- razorpay/stripe/paytm etc.
  provider_tx_id text,
  status payment_status DEFAULT 'pending',
  paid_at timestamptz,
  created_at timestamptz DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_payments_profile ON payments(profile_id);
CREATE INDEX IF NOT EXISTS idx_payments_status ON payments(status);

-- Coupons / discounts
CREATE TABLE IF NOT EXISTS coupons (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  code text UNIQUE NOT NULL,
  description text,
  discount_percent int CHECK (discount_percent BETWEEN 0 AND 100),
  max_discount numeric(10,2),
  valid_from timestamptz,
  valid_until timestamptz,
  active boolean DEFAULT true
);

-- Apply coupon to invoice
CREATE TABLE IF NOT EXISTS invoice_coupons (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  invoice_id uuid REFERENCES invoices(id) ON DELETE CASCADE,
  coupon_id uuid REFERENCES coupons(id) ON DELETE SET NULL,
  applied_at timestamptz DEFAULT now(),
  discount_amount numeric(10,2) DEFAULT 0
);

-- Files / attachments (posters, receipts, projects)
CREATE TABLE IF NOT EXISTS attachments (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  owner_profile uuid REFERENCES profiles(id),
  ref_table text,    -- e.g., 'events','invoices','teams'
  ref_id text,       -- id in the referenced table as text (flexible)
  file_name text,
  file_url text,
  mime_type text,
  size_bytes int,
  created_at timestamptz DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_attachments_owner ON attachments(owner_profile);

-- Audit log (simple)
CREATE TABLE IF NOT EXISTS audit_logs (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  actor_profile uuid REFERENCES profiles(id),
  action text NOT NULL,
  target_table text,
  target_id text,
  metadata jsonb,
  created_at timestamptz DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_audit_actor ON audit_logs(actor_profile);

-- OPTIONAL: sample trigger to update updated_at on profiles
CREATE OR REPLACE FUNCTION fn_set_timestamp()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS tr_profiles_updated_at ON profiles;
CREATE TRIGGER tr_profiles_updated_at
  BEFORE UPDATE ON profiles
  FOR EACH ROW EXECUTE FUNCTION fn_set_timestamp();

-- SAMPLE SEED DATA (safe / non-sensitive)
INSERT INTO profiles (id, full_name, email)
  SELECT gen_random_uuid(), 'Alice Sharma', 'alice@example.edu'
  WHERE NOT EXISTS (SELECT 1 FROM profiles WHERE email='alice@example.edu');

INSERT INTO profiles (id, full_name, email)
  SELECT gen_random_uuid(), 'Rahul Gupta', 'rahul@example.edu'
  WHERE NOT EXISTS (SELECT 1 FROM profiles WHERE email='rahul@example.edu');

-- sample event
INSERT INTO events (title, slug, description, event_type, start_at, end_at, created_by)
  SELECT 'Intro to Competitive Programming', 'intro-cp', 'Beginner CP workshop', 'workshop',
         NOW() + INTERVAL '14 days', NOW() + INTERVAL '14 days 3 hours',
         p.id
  FROM profiles p WHERE p.email='alice@example.edu'
  ON CONFLICT (slug) DO NOTHING;

-- sample invoice and payment
WITH p AS (SELECT id FROM profiles WHERE email='rahul@example.edu' LIMIT 1)
INSERT INTO invoices (invoice_no, profile_id, description, amount, due_at)
  SELECT 'INV-2025-0001', p.id, 'Annual Club Membership (Student)', 499.00, NOW() + INTERVAL '14 days'
  FROM p
  WHERE NOT EXISTS (SELECT 1 FROM invoices WHERE invoice_no='INV-2025-0001');

