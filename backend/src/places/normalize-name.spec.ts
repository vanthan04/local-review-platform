import { normalizeName } from './normalize-name.js';

describe('normalizeName', () => {
  it.each([
    ['  Cà Phê  Đen-Đá ', 'ca phe den da'],
    ['PHỞ HÒA (Quận 3)', 'pho hoa quan 3'],
    ['Cộng Cà Phê'.normalize('NFD'), 'cong ca phe'],
    ['すし 店', 'すし 店'],
    ['!!!', ''],
  ])('%s', (name, expected) => {
    expect(normalizeName(name)).toBe(expected);
  });
});
