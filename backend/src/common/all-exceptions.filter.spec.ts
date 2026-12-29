import { Prisma } from '../generated/prisma/client.js';
import { safeStack } from './all-exceptions.filter.js';

describe('safeStack', () => {
  it('leaves out what a database error quotes', () => {
    const stack = safeStack(
      new Prisma.PrismaClientValidationError(
        'Invalid create():\n{\n  email: "lan@example.com"\n}',
        { clientVersion: '7' },
      ),
    );
    expect(stack).toMatch(/^PrismaClientValidationError\n\s+at /);
    expect(stack).not.toContain('lan@example.com');
  });

  it('keeps other errors', () => {
    expect(safeStack(new Error('Broken'))).toMatch(/^Error: Broken\n/);
  });
});
