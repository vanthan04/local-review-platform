import { SetMetadata } from '@nestjs/common';

export const ACCESS = 'access';
export type Access = 'public' | 'optional';

/** Lets a route be called without an access token. */
export const Public = () => SetMetadata(ACCESS, 'public' satisfies Access);

/** Works without an access token, but identifies the user when one is sent. */
export const OptionalAuth = () =>
  SetMetadata(ACCESS, 'optional' satisfies Access);
