import express from 'express';
import { mkdtempSync, writeFileSync } from 'fs';
import { tmpdir } from 'os';
import { join } from 'path';
import request from 'supertest';
import { requireSignedMedia, signMediaUrl } from './signed-media';

describe('/uploads behind requireSignedMedia (S2)', () => {
  process.env.JWT_SECRET = 'test-secret';
  const dir = mkdtempSync(join(tmpdir(), 'uploads-'));
  writeFileSync(join(dir, 'a.jpg'), 'img');
  const app = express();
  app.use('/uploads', requireSignedMedia, express.static(dir));

  it('serves a signed URL', async () => {
    await request(app).get(signMediaUrl('/uploads/a.jpg')).expect(200);
  });

  it('refuses the bare URL and a signature made for another file', async () => {
    await request(app).get('/uploads/a.jpg').expect(403);
    const otherSig = signMediaUrl('/uploads/b.jpg').split('?')[1];
    await request(app).get(`/uploads/a.jpg?${otherSig}`).expect(403);
  });
});
