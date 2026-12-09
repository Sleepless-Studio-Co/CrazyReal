import { promises as fs } from 'fs';
import { join } from 'path';
import { deleteUploads } from './delete-uploads';

describe('deleteUploads', () => {
  it('unlinks only files inside uploads/, never outside (S2)', async () => {
    const unlink = jest.spyOn(fs, 'unlink').mockResolvedValue(undefined);

    await deleteUploads([
      '/uploads/a.jpg',
      '/uploads/../../etc/passwd',
      null,
      'http://x/y.jpg',
    ]);

    expect(unlink.mock.calls.map(([path]) => path)).toEqual([
      join(process.cwd(), 'uploads', 'a.jpg'),
      join(process.cwd(), 'uploads', 'passwd'),
    ]);
    unlink.mockRestore();
  });
});
