import { promises as fs } from 'fs';
import { basename, join } from 'path';

/**
 * S2 / P8 : supprime du disque les médias "/uploads/..." donnés. Les erreurs
 * sont ignorées : la ligne en base est déjà partie, un fichier manquant n'est
 * pas un échec. A appeler APRÈS la suppression en base.
 */
export async function deleteUploads(urls: (string | null | undefined)[]) {
  await Promise.all(
    urls
      .filter((url): url is string => !!url && url.startsWith('/uploads/'))
      .map((url) =>
        // basename : jamais de "../" venant de la base.
        fs
          .unlink(join(process.cwd(), 'uploads', basename(url)))
          .catch(() => undefined),
      ),
  );
}
