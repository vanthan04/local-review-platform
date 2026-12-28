import { randomUUID } from 'node:crypto';
import { Logger } from '@nestjs/common';
import type { NextFunction, Request, Response } from 'express';

export const REQUEST_ID_HEADER = 'X-Request-Id';

const logger = new Logger('HTTP');

/** Assigns a request ID and logs one line per completed request. */
export function requestContext(
  req: Request,
  res: Response,
  next: NextFunction,
): void {
  const requestId = randomUUID();
  const startedAt = performance.now();
  // Query strings can hold precise user coordinates, so only the path is kept.
  const path = req.originalUrl.split('?')[0];
  res.locals.requestId = requestId;
  res.setHeader(REQUEST_ID_HEADER, requestId);
  res.on('finish', () => {
    logger.log({
      requestId,
      method: req.method,
      path,
      status: res.statusCode,
      durationMs: Math.round(performance.now() - startedAt),
    });
  });
  next();
}
