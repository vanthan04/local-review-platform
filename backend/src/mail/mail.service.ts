import { Injectable, OnApplicationShutdown } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { createTransport, type Transporter } from 'nodemailer';
import type { EnvironmentVariables } from '../config/env.validation.js';

@Injectable()
export class MailService implements OnApplicationShutdown {
  private readonly transport: Transporter;

  constructor(config: ConfigService<EnvironmentVariables, true>) {
    this.transport = createTransport(config.get('SMTP_URL', { infer: true }), {
      from: config.get('MAIL_FROM', { infer: true }),
    });
  }

  /** Runs after the last request has been answered. */
  onApplicationShutdown(): void {
    this.transport.close();
  }

  async sendPasswordReset(
    to: string,
    token: string,
    validMinutes: number,
  ): Promise<void> {
    await this.transport.sendMail({
      to,
      subject: 'Đặt lại mật khẩu Local Review Map',
      text: [
        'Bạn vừa yêu cầu đặt lại mật khẩu. Nhập mã sau trong ứng dụng:',
        '',
        token,
        '',
        `Mã có hiệu lực trong ${validMinutes} phút và chỉ dùng được một lần.`,
        'Nếu bạn không yêu cầu, hãy bỏ qua email này.',
      ].join('\n'),
    });
  }
}
