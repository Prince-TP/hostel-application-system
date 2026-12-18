# HostelHub frontend

React and Tailwind CSS client for the HostelHub API. The existing app stylesheet is retained to preserve the current interface.

## Local development

```powershell
cd frontend
npm install
Copy-Item .env.example .env.local
npm run dev
```

Set `VITE_API_URL` in `.env.local` to the backend API base URL, including `/api/v1`.

## Vercel

Create a separate Vercel project for this directory and set its Root Directory to `frontend`. Vercel should use `npm run build` and `dist`. Configure `VITE_API_URL` to the deployed backend URL ending in `/api/v1`, then redeploy whenever that value changes.

Never put database credentials or server-only secrets in `VITE_*` variables; Vite embeds those values in the public client bundle.
