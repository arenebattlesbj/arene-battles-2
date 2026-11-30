import "reflect-metadata";
import { NestFactory } from "@nestjs/core";
import { AppModule, configureApp } from "./app.module.ts";
import { loadConfig } from "./config.ts";

const config = loadConfig();
const app = await NestFactory.create(AppModule.register(config), { rawBody: true });
configureApp(app);
app.enableShutdownHooks();
await app.listen(config.port, "0.0.0.0");
console.log(`API Arène sur le port ${config.port}${config.regieToken ? "" : " (REGIE_TOKEN vide : régie fermée)"}`);
