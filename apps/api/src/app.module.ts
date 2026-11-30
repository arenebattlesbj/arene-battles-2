import {
  Global,
  BadRequestException,
  Inject,
  Injectable,
  Module,
  ValidationPipe,
  type DynamicModule,
  type INestApplication,
  type OnApplicationShutdown,
} from "@nestjs/common";
import type { Pool } from "pg";
import { BattleRepository } from "./battle/battle.repository.ts";
import { BattlesController } from "./battle/battles.controller.ts";
import { BattlesGateway } from "./battle/battles.gateway.ts";
import { BattlesService } from "./battle/battles.service.ts";
import { CLOCK, systemClock, type Clock } from "./clock.ts";
import { CONFIG, type AppConfig } from "./config.ts";
import { createPool, DB_POOL } from "./db/database.ts";
import { AuthModule } from "./auth/auth.module.ts";
import { PaymentsController } from "./payments/payments.controller.ts";
import { PaymentsRepository } from "./payments/payments.repository.ts";
import { PaymentsService } from "./payments/payments.service.ts";
import { RuleViolationFilter } from "./rule-violation.filter.ts";
import { TournamentController } from "./tournament/tournament.controller.ts";
import { TournamentRepository } from "./tournament/tournament.repository.ts";
import { TournamentService } from "./tournament/tournament.service.ts";

@Injectable()
class PoolShutdown implements OnApplicationShutdown {
  private readonly pool: Pool;

  constructor(@Inject(DB_POOL) pool: Pool) {
    this.pool = pool;
  }

  async onApplicationShutdown(): Promise<void> {
    await this.pool.end();
  }
}

@Global()
@Module({})
class CoreModule {
  static register(config: AppConfig, clock: Clock = systemClock): DynamicModule {
    return {
      module: CoreModule,
      global: true,
      providers: [
        { provide: CONFIG, useValue: config },
        { provide: CLOCK, useValue: clock },
        { provide: DB_POOL, useFactory: () => createPool(config) },
        PoolShutdown,
      ],
      exports: [CONFIG, CLOCK, DB_POOL],
    };
  }
}

@Module({})
export class AppModule {
  /** La configuration et l'horloge sont passées de l'extérieur : les tests y mettent les leurs. */
  static register(config: AppConfig, clock: Clock = systemClock): DynamicModule {
    return {
      module: AppModule,
      imports: [CoreModule.register(config, clock), AuthModule],
      controllers: [BattlesController, TournamentController, PaymentsController],
      providers: [
        BattleRepository,
        BattlesService,
        BattlesGateway,
        TournamentRepository,
        TournamentService,
        PaymentsRepository,
        PaymentsService,
      ],
    };
  }
}

/** Réglages communs au serveur et aux tests : validation des requêtes, erreurs du règlement en 409. */
export function configureApp(app: INestApplication): void {
  app.useGlobalPipes(
    new ValidationPipe({
      whitelist: true,
      forbidNonWhitelisted: true,
      transform: true,
      exceptionFactory: () => new BadRequestException("Les données envoyées sont invalides."),
    }),
  );
  app.useGlobalFilters(new RuleViolationFilter());
}
