import { PoolClient } from 'pg';

export interface Invoice {
  id: string;
  org_id: string;
  service_order_id: string;
  amount_cents: number;
  status: string;
}

/**
 * Fetch a single invoice by id. There is intentionally no org_id filter in the
 * SQL here — tenant scoping is meant to be enforced by the database (RLS), so
 * the repository layer can stay simple and can't "forget" the filter.
 */
export async function getInvoiceById(
  client: PoolClient,
  invoiceId: string,
): Promise<Invoice | null> {
  const { rows } = await client.query<Invoice>(
    'SELECT id, org_id, service_order_id, amount_cents, status FROM invoices WHERE id = $1',
    [invoiceId],
  );
  return rows[0] ?? null;
}

/** List every invoice visible to the current tenant context. */
export async function listInvoices(client: PoolClient): Promise<Invoice[]> {
  const { rows } = await client.query<Invoice>(
    'SELECT id, org_id, service_order_id, amount_cents, status FROM invoices ORDER BY id',
  );
  return rows;
}

export interface Payment {
  id: string;
  org_id: string;
  invoice_id: string;
  amount_cents: number;
  method: string;
}

/** List every payment visible to the current tenant context. */
export async function listPayments(client: PoolClient): Promise<Payment[]> {
  const { rows } = await client.query<Payment>(
    'SELECT id, org_id, invoice_id, amount_cents, method FROM payments ORDER BY id',
  );
  return rows;
}
