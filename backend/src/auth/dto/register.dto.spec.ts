import { plainToInstance } from 'class-transformer';
import { validate } from 'class-validator';
import { RegisterDto } from './register.dto';

const check = async (body: object) => {
  const dto = plainToInstance(RegisterDto, body);
  const errors = await validate(dto);
  return { dto, fields: errors.map((e) => e.property) };
};

describe('RegisterDto (S7)', () => {
  const valid = {
    email: 'bob@test.fr',
    password: 'motdepasse',
    username: 'bob_42',
  };

  it('accepts a valid account and normalizes the email', async () => {
    const { dto, fields } = await check({ ...valid, email: '  BOB@Test.fr ' });
    expect(fields).toEqual([]);
    expect(dto.email).toBe('bob@test.fr');
  });

  it('rejects a password shorter than 8 characters', async () => {
    expect((await check({ ...valid, password: 'a' })).fields).toEqual([
      'password',
    ]);
  });

  it.each(['a/b c#?', 'ab', 'x'.repeat(25), 'bob@home'])(
    'rejects the username %p',
    async (username) => {
      expect((await check({ ...valid, username })).fields).toEqual([
        'username',
      ]);
    },
  );
});
