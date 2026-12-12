# EyeBreak Chat API for Vercel

Standalone Vercel serverless backend for the EyeBreak website chatbot.

## Deploy

```bash
cd website/chat-vercel
vercel
```

Then add this environment variable in Vercel:

```bash
GROQ_API_KEY=your_groq_api_key_here
```

Redeploy for production:

```bash
vercel --prod
```

Use the deployed API URL when building the Firebase site:

```bash
cd ../
VITE_CHAT_API_URL=https://your-vercel-project.vercel.app/api/chat npm run build
firebase deploy --only hosting
```
