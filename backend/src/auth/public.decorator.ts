import { SetMetadata } from '@nestjs/common';

export const IS_PUBLIC = 'isPublic';

/** Lets a route be called without an access token. */
export const Public = () => SetMetadata(IS_PUBLIC, true);
