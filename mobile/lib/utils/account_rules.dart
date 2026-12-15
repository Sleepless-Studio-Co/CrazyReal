/// Account field rules, kept in line with the backend DTOs
/// (backend/src/auth/dto/register.dto.ts).
library;

/// 3 to 24 letters, digits, `_` or `.`.
final RegExp usernamePattern = RegExp(r'^[A-Za-z0-9_.]{3,24}$');

const int passwordMinLength = 8;

/// bcrypt ignores everything past 72 bytes, so the backend refuses more.
const int passwordMaxLength = 72;
