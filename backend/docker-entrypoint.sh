#!/bin/sh
set -eu

# Apply pending versioned migrations before starting the application.
# `migrate deploy` never resets data and never accepts data loss.
echo "Applying pending Prisma migrations..."
npx prisma migrate deploy

exec "$@"
