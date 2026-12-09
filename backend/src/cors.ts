// Liste d'origines séparées par des virgules. Sans valeur : toutes (dev).
// Les apps mobiles natives ne sont pas concernées par CORS.
export const corsOrigins: string[] | true = process.env.CORS_ORIGIN
  ? process.env.CORS_ORIGIN.split(',').map((origin) => origin.trim())
  : true;
