import { Injectable, ServiceUnavailableException } from "@nestjs/common";
import type { EmailCodePurpose } from "./auth.repository.ts";

export const MAILER = Symbol("MAILER");

export interface Mailer {
  sendCode(email: string, code: string, purpose: EmailCodePurpose): Promise<void>;
}

@Injectable()
export class ConsoleMailer implements Mailer {
  async sendCode(_email: string, _code: string, _purpose: EmailCodePurpose): Promise<void> {
    console.info("Simulation d'envoi d'un e-mail d'authentification.");
  }
}

@Injectable()
export class UnavailableMailer implements Mailer {
  async sendCode(_email: string, _code: string, _purpose: EmailCodePurpose): Promise<void> {
    throw new ServiceUnavailableException("L'envoi des e-mails n'est pas encore configuré.");
  }
}
