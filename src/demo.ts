import { pool, withOrgContext } from './db';
import { getInvoiceById, listInvoices } from './repository';

const ORG_A = '11111111-1111-1111-1111-111111111111';
const ORG_B_INVOICE = 'b0000000-0000-0000-0000-00000000b1f0'; // belongs to Org B

async function main() {
  await withOrgContext(ORG_A, async (client) => {
    const mine = await listInvoices(client);
    console.log(`Org A context — listInvoices() returned ${mine.length} row(s):`);
    for (const inv of mine) {
      console.log(`  ${inv.id}  org=${inv.org_id}  $${(inv.amount_cents / 100).toFixed(2)}`);
    }

    const other = await getInvoiceById(client, ORG_B_INVOICE);
    if (other) {
      console.log('\n❌ While in Org A context we just read an Org B invoice:');
      console.log(`   ${other.id}  org=${other.org_id}  $${(other.amount_cents / 100).toFixed(2)}`);
    } else {
      console.log("\n✅ Org B's invoice is not visible from Org A context.");
    }
  });

  await pool.end();
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
