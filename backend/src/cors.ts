import 'dotenv/config';

// Origines autorisées (REST + tous les gateways), via CORS_ORIGINS séparées par des virgules.
// Non défini : tout est autorisé en dev, rien en production.
// `[]` et non `false` : le middleware `cors` traite `origin: false` comme "pas de restriction".
// Les clients mobiles natifs ne sont pas concernés par CORS.
export const corsOrigins: string[] | true = process.env.CORS_ORIGINS
  ? process.env.CORS_ORIGINS.split(',')
      .map((o) => o.trim())
      .filter(Boolean)
  : process.env.NODE_ENV === 'production'
    ? []
    : true;
