import { Module } from '@nestjs/common';
import { PractitionersController } from './practitioners.controller';

@Module({ controllers: [PractitionersController] })
export class PractitionersModule {}
