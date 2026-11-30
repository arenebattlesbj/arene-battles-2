import { Catch, HttpStatus, type ArgumentsHost, type ExceptionFilter } from "@nestjs/common";
import { RuleViolation } from "./battle/errors.ts";

interface HttpResponse {
  status(code: number): { json(body: unknown): void };
}

/** Commande refusée par le règlement : 409, avec le code (pour la régie) et le message en français. */
@Catch(RuleViolation)
export class RuleViolationFilter implements ExceptionFilter {
  catch(error: RuleViolation, host: ArgumentsHost): void {
    host.switchToHttp().getResponse<HttpResponse>().status(HttpStatus.CONFLICT).json({ code: error.code, message: error.message });
  }
}
