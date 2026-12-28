import {
  argon2,
  type Argon2Parameters,
  randomBytes,
  timingSafeEqual,
} from 'node:crypto';
import { promisify } from 'node:util';

const argon2Async = promisify(argon2) as (
  algorithm: 'argon2id',
  parameters: Argon2Parameters,
) => Promise<Buffer>;

// OWASP minimum for Argon2id: 19 MiB, 2 passes, 1 lane.
const CURRENT = { memory: 19_456, passes: 2, parallelism: 1 };
const FORMAT =
  /^\$argon2id\$v=19\$m=(\d+),t=(\d+),p=(\d+)\$([\w+/]+)\$([\w+/]+)$/;

const encode = (value: Buffer) => value.toString('base64').replace(/=+$/, '');

/** Hashes a password into the standard PHC string format. */
export async function hashPassword(password: string): Promise<string> {
  const nonce = randomBytes(16);
  const hash = await argon2Async('argon2id', {
    ...CURRENT,
    message: password,
    nonce,
    tagLength: 32,
  });
  const { memory, passes, parallelism } = CURRENT;
  return `$argon2id$v=19$m=${memory},t=${passes},p=${parallelism}$${encode(nonce)}$${encode(hash)}`;
}

export async function verifyPassword(
  stored: string,
  password: string,
): Promise<boolean> {
  const match = FORMAT.exec(stored);
  if (!match) return false;
  const expected = Buffer.from(match[5], 'base64');
  const actual = await argon2Async('argon2id', {
    memory: Number(match[1]),
    passes: Number(match[2]),
    parallelism: Number(match[3]),
    message: password,
    nonce: Buffer.from(match[4], 'base64'),
    tagLength: expected.length,
  });
  return timingSafeEqual(actual, expected);
}
