# HostelHub frontend

React and Tailwind CSS client for the HostelHub API. The existing app stylesheet is retained to preserve the current interface.

## Local development

```powershell
cd frontend
npm install
Copy-Item .env.example .env.local
npm run dev
```

Set `VITE_API_URL` in `.env.local` to the backend API base URL, including `/api/v1`. Production builds default to the deployed HostelHub API; set `VITE_API_URL` when using a different backend.

## Vercel

Create a separate Vercel project for this directory and set its Root Directory to `frontend`. Vercel should use `npm run build` and `dist`. The default production API URL is the deployed backend; set `VITE_API_URL` to override it, then redeploy whenever that value changes.

Never put database credentials or server-only secrets in `VITE_*` variables; Vite embeds those values in the public client bundle.
