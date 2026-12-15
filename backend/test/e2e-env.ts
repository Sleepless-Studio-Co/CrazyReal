import { mkdtempSync } from 'fs';
import { tmpdir } from 'os';
import { join } from 'path';

// Runs before each e2e file is loaded (jest `setupFiles`). The security suite
// talks to a real, disposable PostgreSQL database: never the dev or prod one.
const url = process.env.E2E_DATABASE_URL;
if (url) {
  process.env.DATABASE_URL = url;
  process.env.JWT_SECRET ??= 'e2e-secret';
  process.env.NODE_ENV = 'test';
  // Uploaded files go to a throwaway folder, not backend/uploads.
  process.env.UPLOADS_DIR = mkdtempSync(join(tmpdir(), 'crazyreal-e2e-'));
  // No real mail, push or translation during tests.
  process.env.RESEND_API_KEY = '';
  process.env.FIREBASE_SERVICE_ACCOUNT = '';
  process.env.API_TRADUCTION = '';
  process.env.BOOTSTRAP_ADMIN = 'false';
}
