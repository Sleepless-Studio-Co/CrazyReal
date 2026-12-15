import { Transform } from 'class-transformer';
import { IsEmail, IsOptional, Matches } from 'class-validator';
import {
  normalizeEmail,
  USERNAME_MESSAGE,
  USERNAME_PATTERN,
} from './register.dto';

export class UpdateProfileDto {
  @IsOptional()
  @Transform(normalizeEmail)
  @IsEmail()
  email?: string;

  @IsOptional()
  @Transform(({ value }: { value: unknown }) =>
    typeof value === 'string' ? value.trim() : value,
  )
  @Matches(USERNAME_PATTERN, { message: USERNAME_MESSAGE })
  username?: string;
}
