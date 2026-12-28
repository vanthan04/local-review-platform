import { hashPassword, verifyPassword } from './password.js';

describe('password hashing', () => {
  it('verifies the right password only', async () => {
    const hash = await hashPassword('Mật khẩu 1');
    expect(hash).toMatch(/^\$argon2id\$v=19\$m=19456,t=2,p=1\$/);
    expect(hash).not.toContain('Mật khẩu 1');
    expect(await verifyPassword(hash, 'Mật khẩu 1')).toBe(true);
    expect(await verifyPassword(hash, 'Mật khẩu 2')).toBe(false);
  });

  it('uses a different salt every time', async () => {
    expect(await hashPassword('same')).not.toBe(await hashPassword('same'));
  });

  it('rejects an unreadable hash', async () => {
    expect(await verifyPassword('not-a-hash', 'x')).toBe(false);
  });
});
