-- Runs once, as the postgres superuser, on first container boot.
--
-- Tenant model: an organization is a tenant. Every tenant table carries org_id,
-- and the application is expected to only ever see rows for the caller's org.

-- ---------------------------------------------------------------------------
-- Application role
-- ---------------------------------------------------------------------------
-- The app connects as this role (NOT as the postgres superuser). It will own
-- the tenant tables below.
CREATE ROLE app_user WITH LOGIN PASSWORD 'app_pw' NOSUPERUSER NOBYPASSRLS;

-- ---------------------------------------------------------------------------
-- Schema
-- ---------------------------------------------------------------------------
CREATE TABLE organizations (
  id   uuid PRIMARY KEY,
  name text NOT NULL
);

CREATE TABLE customers (
  id     uuid PRIMARY KEY,
  org_id uuid NOT NULL REFERENCES organizations(id),
  name   text NOT NULL
);

CREATE TABLE service_orders (
  id          uuid PRIMARY KEY,
  org_id      uuid NOT NULL REFERENCES organizations(id),
  customer_id uuid NOT NULL REFERENCES customers(id),
  so_number   text NOT NULL,
  status      text NOT NULL DEFAULT 'draft'
);

CREATE TABLE invoices (
  id               uuid PRIMARY KEY,
  org_id           uuid NOT NULL REFERENCES organizations(id),
  service_order_id uuid NOT NULL REFERENCES service_orders(id),
  amount_cents     integer NOT NULL,
  status           text NOT NULL DEFAULT 'draft'
);

CREATE TABLE payments (
  id           uuid PRIMARY KEY,
  org_id       uuid NOT NULL REFERENCES organizations(id),
  invoice_id   uuid NOT NULL REFERENCES invoices(id),
  amount_cents integer NOT NULL,
  method       text NOT NULL DEFAULT 'card'
);

-- The application role owns the tenant tables.
ALTER TABLE organizations  OWNER TO app_user;
ALTER TABLE customers      OWNER TO app_user;
ALTER TABLE service_orders OWNER TO app_user;
ALTER TABLE invoices       OWNER TO app_user;
ALTER TABLE payments       OWNER TO app_user;

-- ---------------------------------------------------------------------------
-- Tenant isolation  (implemented by an AI assistant; committed by a teammate)
-- ---------------------------------------------------------------------------
-- RLS is enabled on every tenant table, with a per-tenant policy. The app sets
-- `app.current_org_id` at the start of each request (see src/db.ts), and the
-- policy restricts every row to the caller's organization.
ALTER TABLE organizations  ENABLE ROW LEVEL SECURITY;
ALTER TABLE customers      ENABLE ROW LEVEL SECURITY;
ALTER TABLE service_orders ENABLE ROW LEVEL SECURITY;
ALTER TABLE invoices       ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant_isolation ON organizations
  USING (id = current_setting('app.current_org_id', true)::uuid);
CREATE POLICY tenant_isolation ON customers
  USING (org_id = current_setting('app.current_org_id', true)::uuid);
CREATE POLICY tenant_isolation ON service_orders
  USING (org_id = current_setting('app.current_org_id', true)::uuid);
CREATE POLICY tenant_isolation ON invoices
  USING (org_id = current_setting('app.current_org_id', true)::uuid);

-- ---------------------------------------------------------------------------
-- Seed data: two organizations, each with one customer / SO / invoice.
-- (Inserted as the superuser, so RLS does not apply to these statements.)
-- ---------------------------------------------------------------------------
INSERT INTO organizations (id, name) VALUES
  ('11111111-1111-1111-1111-111111111111', 'Org A — Acme Fleet'),
  ('22222222-2222-2222-2222-222222222222', 'Org B — Rival Trucking');

INSERT INTO customers (id, org_id, name) VALUES
  ('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '11111111-1111-1111-1111-111111111111', 'Acme Customer 1'),
  ('bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb', '22222222-2222-2222-2222-222222222222', 'Rival Customer 1');

INSERT INTO service_orders (id, org_id, customer_id, so_number, status) VALUES
  ('a0000000-0000-0000-0000-0000000000a1', '11111111-1111-1111-1111-111111111111', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '000001', 'in_progress'),
  ('b0000000-0000-0000-0000-0000000000b1', '22222222-2222-2222-2222-222222222222', 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb', '000002', 'in_progress');

INSERT INTO invoices (id, org_id, service_order_id, amount_cents, status) VALUES
  ('a0000000-0000-0000-0000-00000000a1f0', '11111111-1111-1111-1111-111111111111', 'a0000000-0000-0000-0000-0000000000a1', 125000, 'draft'),
  ('b0000000-0000-0000-0000-00000000b1f0', '22222222-2222-2222-2222-222222222222', 'b0000000-0000-0000-0000-0000000000b1', 999900, 'sent');

INSERT INTO payments (id, org_id, invoice_id, amount_cents, method) VALUES
  ('a1a1a1a1-0000-0000-0000-000000000001', '11111111-1111-1111-1111-111111111111', 'a0000000-0000-0000-0000-00000000a1f0', 125000, 'card'),
  ('b2b2b2b2-0000-0000-0000-000000000002', '22222222-2222-2222-2222-222222222222', 'b0000000-0000-0000-0000-00000000b1f0', 999900, 'ach');
