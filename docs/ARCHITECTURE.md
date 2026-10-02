# Architecture

## Client

The Flutter client is offline-first. Study data and chat history are stored locally with Isar. Riverpod owns reactive application state while UI widgets remain focused on presentation and interaction.

## AI

The client sends only the user prompt to the gateway. The gateway authenticates to the upstream provider using a server-side API key, validates payload size, applies a basic IP rate limit, and returns a normalized `{reply}` response.

## Reliability

The client accepts a primary and optional fallback gateway endpoint. Deploying these endpoints on independent infrastructure avoids making the mobile application's availability dependent on a single DNS or network path.

## Security

No provider API key is shipped in the APK. Production gateway secrets are supplied by the hosting platform secret manager or environment-secret facility.
