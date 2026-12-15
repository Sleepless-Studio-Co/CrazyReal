import { isSingleEmoji } from './upvotes.controller';

describe('isSingleEmoji', () => {
  it.each(['🔥', '❤️', '👍🏽', '👨‍👩‍👧', '🇫🇷', '#️⃣', '☺️'])('accepts %s', (emoji) => {
    expect(isSingleEmoji(emoji)).toBe(true);
  });

  it.each(['', 'a', 'lol', '🔥🔥', '🔥 ', 'x'.repeat(300), 42, null])(
    'rejects %p',
    (value) => {
      expect(isSingleEmoji(value)).toBe(false);
    },
  );
});
