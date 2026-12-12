# EyeBreak Chat Worker

Cloudflare Worker that proxies chatbot requests to Groq without exposing the API key in the browser.

## Setup

```bash
cd website/chat-worker
npm install
npx wrangler login
npx wrangler secret put GROQ_API_KEY
npx wrangler deploy
```

After deploy, copy the Worker URL and use it when building the Firebase site:

```bash
cd ../
VITE_CHAT_API_URL=https://your-worker.workers.dev npm run build
firebase deploy --only hosting
```
