import { Transform } from 'class-transformer';
import {
  IsEmail,
  IsString,
  Matches,
  MaxLength,
  MinLength,
} from 'class-validator';

// S7 : pseudo utilisable dans une URL (ajout d'ami, profil). Même alphabet que
// les pseudos générés pour la connexion Google (UsersService).
export const USERNAME_PATTERN = /^[A-Za-z0-9_.]{3,24}$/;
export const USERNAME_MESSAGE =
  'username must be 3 to 24 characters: letters, digits, "_" or "."';

export const normalizeEmail = ({ value }: { value: unknown }) =>
  typeof value === 'string' ? value.trim().toLowerCase() : value;

export class RegisterDto {
  @Transform(normalizeEmail)
  @IsEmail()
  email: string;

  @IsString()
  @MinLength(8)
  // bcrypt ignore tout ce qui dépasse 72 octets.
  @MaxLength(72)
  password: string;

  @Transform(({ value }: { value: unknown }) =>
    typeof value === 'string' ? value.trim() : value,
  )
  @Matches(USERNAME_PATTERN, { message: USERNAME_MESSAGE })
  username: string;
}
