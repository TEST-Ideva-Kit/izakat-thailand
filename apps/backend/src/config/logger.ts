import winston from 'winston';
import { env } from './env';

const { combine, timestamp, errors, json, colorize, simple } = winston.format;

export const logger = winston.createLogger({
  level: env.nodeEnv === 'production' ? 'info' : 'debug',
  format: combine(timestamp(), errors({ stack: true }), json()),
  defaultMeta: { service: 'izakat-backend' },
  transports: [
    new winston.transports.Console({
      format:
        env.nodeEnv === 'production' ? combine(timestamp(), json()) : combine(colorize(), simple()),
    }),
  ],
});
