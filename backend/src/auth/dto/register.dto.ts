import { Transform } from 'class-transformer';
import {
  IsEmail,
  IsString,
  Matches,
  MaxLength,
  MinLength,
} from 'class-validator';

/** 3–24 letters, digits, `_` or `.` — safe in URLs and friend requests. */
export const USERNAME_PATTERN = /^[A-Za-z0-9_.]{3,24}$/;
export const USERNAME_RULE_MESSAGE =
  'username must be 3-24 characters: letters, digits, "_" or "."';

const trim = ({ value }: { value: unknown }) =>
  typeof value === 'string' ? value.trim() : value;

export class RegisterDto {
  @Transform(({ value }: { value: unknown }) =>
    typeof value === 'string' ? value.trim().toLowerCase() : value,
  )
  @IsEmail()
  @MaxLength(254)
  email: string;

  @IsString()
  @MinLength(8)
  // bcrypt ignores everything after 72 bytes.
  @MaxLength(72)
  password: string;

  @Transform(trim)
  @IsString()
  @Matches(USERNAME_PATTERN, { message: USERNAME_RULE_MESSAGE })
  username: string;
}
