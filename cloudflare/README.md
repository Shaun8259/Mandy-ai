# MANDY AI relay

The Worker verifies Firebase ID tokens for protected requests and calls NVIDIA Nemotron. It exposes a public health check and authenticated chat and shared reference endpoints.

## Configure

1. In `wrangler.jsonc`, choose a Worker name and set `FIREBASE_PROJECT_ID` to your Firebase project ID. Set `NVIDIA_MODEL` if you want to change the model.
2. Add your NVIDIA key using Wrangler's secret storage.
3. Deploy, then pass the HTTPS Worker URL to the mobile app using `MANDY_API_URL`.

```sh
npx wrangler secret put NVIDIA_API_KEY
npx wrangler deploy
```

For local testing, run `npx wrangler dev` and put any local secrets in the ignored `.dev.vars` file. `GET /health` checks if the Worker is responding. `POST /api/chat` and `GET /api/knowledge` require a Firebase ID token issued by the configured project.

An optional `MANDY_PERSONA_JSON` secret can provide a `systemPrompt` string and a `sharedReferences` array. Each entry has `category`, `source`, and `content` strings. Shared references can be retrieved by every signed-in user, so include only content approved for that audience.
