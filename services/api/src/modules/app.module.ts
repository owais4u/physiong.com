import { Module } from '@nestjs/common';
import { AppointmentsModule } from './appointments/appointments.module';
import { OrganizationsModule } from './organizations/organizations.module';
import { DatabaseModule } from './database/database.module';
import { EncountersModule } from './encounters/encounters.module';
import { HealthModule } from './health/health.module';
import { PatientsModule } from './patients/patients.module';
import { PractitionersModule } from './practitioners/practitioners.module';
import { RedisModule } from './redis/redis.module';
import { SecurityModule } from './security/security.module';

@Module({
  imports: [DatabaseModule, RedisModule, SecurityModule, HealthModule, OrganizationsModule, PractitionersModule, PatientsModule, AppointmentsModule, EncountersModule],
})
export class AppModule {}
