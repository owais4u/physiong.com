import { Module } from '@nestjs/common';
import { EncountersController } from './encounters.controller';

@Module({ controllers: [EncountersController] })
export class EncountersModule {}
