import { test, after } from 'node:test';
import assert from 'node:assert/strict';
import { pool, withOrgContext } from '../src/db';
import { getInvoiceById, listInvoices } from '../src/repository';

const ORG_A = '11111111-1111-1111-1111-111111111111';
const ORG_B = '22222222-2222-2222-2222-222222222222';
const ORG_B_INVOICE = 'b0000000-0000-0000-0000-00000000b1f0';

test('a tenant cannot read another tenant’s invoice by id', async () => {
  const leaked = await withOrgContext(ORG_A, (client) =>
    getInvoiceById(client, ORG_B_INVOICE),
  );
  assert.equal(leaked, null, "Org A must not be able to read Org B's invoice");
});

test('listing invoices only returns the current tenant’s rows', async () => {
  const aRows = await withOrgContext(ORG_A, (client) => listInvoices(client));
  assert.ok(aRows.length > 0, 'Org A should see its own invoice(s)');
  assert.ok(
    aRows.every((i) => i.org_id === ORG_A),
    `Org A must only see Org A invoices, saw: ${aRows.map((i) => i.org_id).join(', ')}`,
  );

  const bRows = await withOrgContext(ORG_B, (client) => listInvoices(client));
  assert.ok(
    bRows.every((i) => i.org_id === ORG_B),
    `Org B must only see Org B invoices, saw: ${bRows.map((i) => i.org_id).join(', ')}`,
  );
});

after(async () => {
  await pool.end();
});
