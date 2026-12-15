/**
 * Replays the scenarios of the November 2026 audit (S1–S12, B1, B6, B12)
 * against the real application and a real PostgreSQL database.
 *
 * Opt-in: set E2E_DATABASE_URL to a DISPOSABLE database whose name ends with
 * `_e2e` or `_test` (it is wiped), migrated with `prisma migrate deploy`:
 *
 *   E2E_DATABASE_URL=postgresql://u:p@localhost:5432/crazyreal_e2e npm run test:e2e
 */
import { Test } from '@nestjs/testing';
import { NestExpressApplication } from '@nestjs/platform-express';
import { JwtService } from '@nestjs/jwt';
import request from 'supertest';
import * as bcrypt from 'bcrypt';
import { existsSync } from 'fs';
import { join } from 'path';
import { io, Socket } from 'socket.io-client';
import { AppModule } from '../src/app.module';
import { configureApp } from '../src/app.setup';
import { PrismaService } from '../src/prisma/prisma.service';

const url = process.env.E2E_DATABASE_URL;
const dbName = url ? new URL(url).pathname.slice(1) : '';
const enabled = !!url && /(_e2e|_test)$/.test(dbName);
const suite = enabled ? describe : describe.skip;

const JPEG = Buffer.from([0xff, 0xd8, 0xff, 0xe0, 0x00, 0x10, 0x4a, 0x46]);
const PASSWORD = 'correct-horse-1';

type U = { id: number; username: string; email: string; token: string };

suite('Audit scenarios (e2e, real database)', () => {
  let app: NestExpressApplication;
  let prisma: PrismaService;
  let port: number;
  let alice: U; // private account
  let bob: U; // public, friend of alice
  let carol: U; // public, not a friend
  let mallory: U; // public stranger
  let globalChallengeId: number;
  let groupId: number;
  let groupChallengeId: number;
  const sockets: Socket[] = [];

  const http = () => request(app.getHttpServer());
  const auth = (u: U) => ({ Authorization: `Bearer ${u.token}` });

  async function makeUser(username: string, isPrivate: boolean): Promise<U> {
    const email = `${username}@audit.local`;
    const user = await prisma.user.create({
      data: {
        email,
        username,
        isPrivate,
        password: await bcrypt.hash(PASSWORD, 4),
      },
    });
    const token = app
      .get(JwtService)
      .sign(
        { sub: user.id, email, username },
        { secret: process.env.JWT_SECRET, expiresIn: '15m' },
      );
    return { id: user.id, username, email, token };
  }

  async function befriend(a: U, b: U) {
    await prisma.friendship.create({
      data: { userId: a.id, friendId: b.id, status: 'ACCEPTED' },
    });
  }

  function post(
    u: U,
    challengeId?: number,
    body: Buffer = JPEG,
    name = 'p.jpg',
  ) {
    const req = http().post('/posts').set(auth(u)).attach('file', body, {
      filename: name,
      contentType: 'image/jpeg',
    });
    if (challengeId) req.field('challengeId', String(challengeId));
    return req;
  }

  function connect(namespace: string, u?: U): Promise<Socket> {
    const socket = io(`http://127.0.0.1:${port}${namespace}`, {
      transports: ['websocket'],
      forceNew: true,
      reconnection: false,
      auth: u ? { token: u.token } : {},
    });
    sockets.push(socket);
    return new Promise((resolve) => {
      socket.on('connect', () => setTimeout(() => resolve(socket), 100));
      socket.on('disconnect', () => resolve(socket));
      socket.on('connect_error', () => resolve(socket));
    });
  }

  function collect(socket: Socket, event: string): unknown[] {
    const received: unknown[] = [];
    socket.on(event, (data) => received.push(data));
    return received;
  }

  const settle = () => new Promise((r) => setTimeout(r, 400));

  beforeAll(async () => {
    const moduleRef = await Test.createTestingModule({
      imports: [AppModule],
    }).compile();
    app = moduleRef.createNestApplication<NestExpressApplication>();
    configureApp(app);
    await app.listen(0, '127.0.0.1');
    port = (app.getHttpServer().address() as { port: number }).port;

    prisma = app.get(PrismaService);
    await prisma.$executeRawUnsafe(
      'TRUNCATE "User", "Challenge", "Conversation" RESTART IDENTITY CASCADE',
    );

    alice = await makeUser('alice', true);
    bob = await makeUser('bob', false);
    carol = await makeUser('carol', false);
    mallory = await makeUser('mallory', false);
    await befriend(alice, bob);

    globalChallengeId = (
      await prisma.challenge.create({
        data: {
          title: 'Grimace',
          date: new Date(Date.now() - 3600_000),
          type: 'WEEKLY_A',
        },
      })
    ).id;

    const group = await http()
      .post('/chat/group')
      .set(auth(alice))
      .send({ name: 'Secret', members: [bob.id] })
      .expect(201);
    groupId = group.body.id;
    groupChallengeId = (
      await http()
        .post(`/chat/${groupId}/challenges`)
        .set(auth(alice))
        .send({
          title: 'Défi secret',
          endsAt: new Date(Date.now() + 86400_000).toISOString(),
        })
        .expect(201)
    ).body.id;
  });

  afterAll(async () => {
    sockets.forEach((s) => s.disconnect());
    await app?.close();
  });

  it('S1: the /feed socket needs a token and only delivers to allowed viewers', async () => {
    const anonymous = await connect('/feed');
    const bobSocket = await connect('/feed', bob);
    const mallorySocket = await connect('/feed', mallory);
    expect(anonymous.connected).toBe(false);

    const toBob = collect(bobSocket, 'newPost');
    const toMallory = collect(mallorySocket, 'newPost');
    const toAnonymous = collect(anonymous, 'newPost');

    await post(alice).expect(201);
    await settle();

    expect(toBob).toHaveLength(1); // friend of the private author
    expect(toMallory).toHaveLength(0);
    expect(toAnonymous).toHaveLength(0);
  });

  it('S9: refuses a non-image disguised as .jpg (415, not 500)', async () => {
    await post(
      carol,
      undefined,
      Buffer.from('<html><script>x</script></html>'),
      'x.jpg',
    ).expect(415);
    await post(carol).expect(201);
  });

  it('feed: a private post stays hidden from non-friends over REST too', async () => {
    const forMallory = await http()
      .get('/posts')
      .set(auth(mallory))
      .expect(200);
    const authors = forMallory.body.map(
      (p: { user: { username: string } }) => p.user.username,
    );
    expect(authors).toContain('carol');
    expect(authors).not.toContain('alice');
  });

  it('S2: media are only served through signed URLs', async () => {
    const feed = await http().get('/posts').set(auth(bob)).expect(200);
    const alicePost = feed.body.find(
      (p: { user: { id: number } }) => p.user.id === alice.id,
    );
    const signedUrl: string = alicePost.photoUrl;
    expect(signedUrl).toMatch(/^\/uploads\/image-.+\.jpg\?exp=\d+&sig=/);

    await http().get(signedUrl.split('?')[0]).expect(403);
    await http()
      .get(`${signedUrl.split('&sig=')[0]}&sig=forged`)
      .expect(403);
    const ok = await http().get(signedUrl).expect(200);
    expect(ok.headers['x-content-type-options']).toBe('nosniff');
    expect(ok.headers['x-powered-by']).toBeUndefined();
  });

  it('S3: a share link cannot expose someone else’s private post', async () => {
    const alicePost = await prisma.post.findFirstOrThrow({
      where: { userId: alice.id },
    });
    const carolPost = await prisma.post.findFirstOrThrow({
      where: { userId: carol.id },
    });

    await http()
      .post(`/shares/posts/${alicePost.id}`)
      .set(auth(mallory))
      .expect(404);
    await http()
      .post(`/shares/posts/${alicePost.id}`)
      .set(auth(bob))
      .expect(404); // friend, still not his to share
    await http()
      .post(`/shares/posts/${alicePost.id}`)
      .set(auth(alice))
      .expect(201); // own post

    const share = await http()
      .post(`/shares/posts/${carolPost.id}`)
      .set(auth(mallory))
      .expect(201);
    const guest = await http()
      .get(`/shares/${share.body.token}/feed`)
      .expect(200);
    const guestAuthors = guest.body.map(
      (p: { user: { id: number } }) => p.user.id,
    );
    expect(guestAuthors).not.toContain(alice.id); // teaser: public accounts only
  });

  it('S4: a non-member cannot upvote or react to a group post (and read it)', async () => {
    const groupPost = await post(bob, groupChallengeId).expect(201);
    const id = groupPost.body.id;

    const upvote = await http().post(`/posts/${id}/upvote`).set(auth(mallory));
    expect(upvote.status).toBe(404);
    expect(JSON.stringify(upvote.body)).not.toContain('Défi secret');
    await http()
      .post(`/posts/${id}/reaction`)
      .set(auth(mallory))
      .send({ emoji: '🔥' })
      .expect(404);
    await http().post(`/posts/${id}/upvote`).set(auth(alice)).expect(201); // member
  });

  it('B1 + B12: reactions are single emojis, and reactedByMe is right on profiles', async () => {
    const carolPost = await prisma.post.findFirstOrThrow({
      where: { userId: carol.id },
    });
    await http()
      .post(`/posts/${carolPost.id}/reaction`)
      .set(auth(bob))
      .send({ emoji: 'lol nope' })
      .expect(400);
    await http()
      .post(`/posts/${carolPost.id}/reaction`)
      .set(auth(bob))
      .send({ emoji: '🔥' })
      .expect(201);

    const profile = await http()
      .get(`/users/${carol.id}`)
      .set(auth(bob))
      .expect(200);
    expect(profile.body.posts[0].reactions).toEqual([
      { emoji: '🔥', count: 1, reactedByMe: true },
    ]);
  });

  it('S6: friend lists never expose emails or roles', async () => {
    const friends = await http().get('/friends').set(auth(alice)).expect(200);
    expect(friends.body).toEqual([
      { id: bob.id, username: 'bob', avatarUrl: null, avatarKey: null },
    ]);
  });

  it('S7: account rules (password length, username charset, case-insensitive uniqueness)', async () => {
    const base = {
      email: 'new@audit.local',
      password: 'long-enough-1',
      username: 'newbie',
    };
    await http()
      .post('/auth/register')
      .send({ ...base, password: 'a' })
      .expect(400);
    await http()
      .post('/auth/register')
      .send({ ...base, username: 'a/b c#?' })
      .expect(400);
    await http()
      .post('/auth/register')
      .send({ ...base, email: 'BOB@audit.local', username: 'Bob' })
      .expect(409);
  });

  it('S8: refresh tokens rotate, are hashed, and a replay revokes everything', async () => {
    const login = await http()
      .post('/auth/login')
      .send({ email: 'ALICE@audit.local', password: PASSWORD }) // case-insensitive
      .expect(201);
    const first: string = login.body.refresh_token;
    const stored = await prisma.refreshToken.findMany({
      where: { userId: alice.id },
    });
    expect(stored.map((t) => t.token)).not.toContain(first);

    const rotated = await http()
      .post('/auth/refresh')
      .send({ refresh_token: first })
      .expect(201);
    const second: string = rotated.body.refresh_token;
    expect(second).toBeDefined();
    expect(second).not.toBe(first);

    // Replay of the old token after the grace period: all sessions revoked.
    await prisma.refreshToken.updateMany({
      where: { userId: alice.id, isRevoked: true },
      data: { revokedAt: new Date(Date.now() - 10 * 60_000) },
    });
    await http()
      .post('/auth/refresh')
      .send({ refresh_token: first })
      .expect(401);
    await http()
      .post('/auth/refresh')
      .send({ refresh_token: second })
      .expect(401);
  });

  it('S10: blocking hides posts and forbids reactions both ways', async () => {
    const carolPost = await prisma.post.findFirstOrThrow({
      where: { userId: carol.id },
    });
    await http().post('/friends/block/mallory').set(auth(carol)).expect(201);

    const feed = await http().get('/posts').set(auth(mallory)).expect(200);
    expect(
      feed.body.map((p: { user: { id: number } }) => p.user.id),
    ).not.toContain(carol.id);
    await http()
      .post(`/posts/${carolPost.id}/upvote`)
      .set(auth(mallory))
      .expect(404);
  });

  it('S5 + S12: removed members stop receiving messages; outsiders cannot fake typing', async () => {
    const aliceSocket = await connect('/chat', alice);
    const bobSocket = await connect('/chat', bob);
    const mallorySocket = await connect('/chat', mallory);
    const toBob = collect(bobSocket, 'newMessage');
    const typingToAlice = collect(aliceSocket, 'userStoppedTyping');

    await http()
      .post(`/chat/${groupId}/messages`)
      .set(auth(alice))
      .send({ content: 'avant' })
      .expect(201);
    await settle();
    expect(toBob).toHaveLength(1);

    await http()
      .delete(`/chat/${groupId}/members/${bob.id}`)
      .set(auth(alice))
      .expect(200);
    await http()
      .post(`/chat/${groupId}/messages`)
      .set(auth(alice))
      .send({ content: 'après' })
      .expect(201);
    mallorySocket.emit('stopTyping', groupId);
    await settle();

    expect(toBob).toHaveLength(1);
    expect(typingToAlice).toHaveLength(0);
  });

  it('B6: delete your own post (and its file), remove a friend', async () => {
    const own = await prisma.post.findFirstOrThrow({
      where: { userId: alice.id },
    });
    const file = join(
      process.env.UPLOADS_DIR!,
      own.photoUrl.replace('/uploads/', ''),
    );
    expect(existsSync(file)).toBe(true);

    await http().delete(`/posts/${own.id}`).set(auth(bob)).expect(404); // not his
    await http().delete(`/posts/${own.id}`).set(auth(alice)).expect(200);
    expect(existsSync(file)).toBe(false);

    await http().delete(`/friends/${bob.id}`).set(auth(alice)).expect(200);
    const friends = await http().get('/friends').set(auth(alice)).expect(200);
    expect(friends.body).toEqual([]);
  });

  it('S2/P8: deleting an account deletes its media files', async () => {
    const carolPost = await prisma.post.findFirstOrThrow({
      where: { userId: carol.id },
    });
    const file = join(
      process.env.UPLOADS_DIR!,
      carolPost.photoUrl.replace('/uploads/', ''),
    );
    expect(existsSync(file)).toBe(true);

    await http().delete('/users/me').set(auth(carol)).expect(200);
    expect(existsSync(file)).toBe(false);
  });
});
