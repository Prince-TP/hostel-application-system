<!doctype html>
<html lang="en">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <meta name="description" content="Interactive API reference for Smart Hostel Management.">
    <title>Smart Hostel API Reference</title>
    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
    <link href="https://fonts.googleapis.com/css2?family=DM+Sans:wght@400;500;600;700&family=Manrope:wght@600;700;800&display=swap" rel="stylesheet">
    <link rel="stylesheet" href="https://cdn.jsdelivr.net/npm/swagger-ui-dist@5.17.14/swagger-ui.css">
    <style>
        :root {
            color-scheme: light;
            --ink: #15362d;
            --muted: #64776f;
            --green: #176b45;
            --green-dark: #105537;
            --line: #dce8df;
            --surface: #f5f9f6;
        }

        * { box-sizing: border-box; }

        body {
            margin: 0;
            background: var(--surface);
            color: var(--ink);
            font-family: "DM Sans", sans-serif;
        }

        .site-header {
            align-items: center;
            background: #fff;
            border-bottom: 1px solid var(--line);
            display: flex;
            justify-content: space-between;
            min-height: 64px;
            padding: 0 max(24px, calc((100vw - 1120px) / 2));
        }

        .brand {
            align-items: center;
            color: var(--ink);
            display: inline-flex;
            font-family: "Manrope", sans-serif;
            font-size: 19px;
            font-weight: 800;
            gap: 10px;
            text-decoration: none;
        }

        .brand-mark {
            align-items: center;
            background: #e7f2e9;
            border-radius: 10px;
            color: var(--green);
            display: inline-flex;
            font-size: 17px;
            height: 34px;
            justify-content: center;
            width: 34px;
        }

        .brand-divider {
            background: var(--line);
            height: 25px;
            margin: 0 3px;
            width: 1px;
        }

        .reference-label {
            color: var(--muted);
            font-size: 13px;
            font-weight: 500;
        }

        .header-actions {
            align-items: center;
            display: flex;
            gap: 12px;
        }

        .header-actions a {
            border: 1px solid var(--line);
            border-radius: 7px;
            color: var(--green-dark);
            font-size: 13px;
            font-weight: 700;
            padding: 9px 13px;
            text-decoration: none;
        }

        .header-actions a.primary {
            background: var(--green);
            border-color: var(--green);
            color: white;
        }

        .intro, #swagger-ui {
            margin-left: auto;
            margin-right: auto;
            max-width: 1120px;
        }

        .intro {
            padding: 30px 0 12px;
        }

        .eyebrow {
            color: var(--green);
            font-size: 12px;
            font-weight: 700;
            letter-spacing: .04em;
            text-transform: uppercase;
        }

        h1 {
            font-family: "Manrope", sans-serif;
            font-size: clamp(26px, 3vw, 36px);
            letter-spacing: -.04em;
            margin: 8px 0;
        }

        .intro p {
            color: var(--muted);
            line-height: 1.65;
            margin: 7px 0;
        }

        .auth-note {
            background: #edf5ef;
            border-left: 3px solid var(--green);
            border-radius: 4px;
            color: #3b5749;
            font-size: 13px;
            margin-top: 15px;
            padding: 10px 13px;
        }

        #swagger-ui {
            padding-bottom: 48px;
        }

        .swagger-ui { color: var(--ink); }
        .swagger-ui .topbar { display: none; }
        .swagger-ui section.models { display: none; }
        .swagger-ui .wrapper { max-width: 1120px; padding: 0; }
        .swagger-ui .info { margin: 12px 0 25px; }
        .swagger-ui .info .title { color: var(--ink); font-family: "Manrope", sans-serif; }
        .swagger-ui .scheme-container {
            background: #fff;
            border: 1px solid var(--line);
            border-radius: 11px;
            box-shadow: none;
            margin: 0 0 14px;
            padding: 16px;
        }
        .swagger-ui .opblock-tag {
            border-bottom-color: var(--line);
            color: var(--ink);
            font-family: "Manrope", sans-serif;
        }
        .swagger-ui .opblock {
            border-radius: 8px;
            box-shadow: none;
        }
        .swagger-ui .btn.authorize {
            border-color: var(--green);
            color: var(--green);
        }
        .swagger-ui .btn.authorize svg { fill: var(--green); }
        .swagger-ui .btn.execute {
            background: var(--green);
            border-color: var(--green);
        }

        @media (max-width: 1168px) {
            .intro, #swagger-ui { margin-left: 24px; margin-right: 24px; }
        }

        @media (max-width: 560px) {
            .site-header { align-items: flex-start; flex-direction: column; gap: 10px; padding: 14px 20px; }
            .header-actions { flex-wrap: wrap; }
            .intro, #swagger-ui { margin-left: 16px; margin-right: 16px; }
            .intro { padding-top: 24px; }
        }
    </style>
</head>
<body>
    <header class="site-header">
        <a class="brand" href="{{ route('home') }}">
            <span class="brand-mark" aria-hidden="true">⌂</span>
            <span>Smart Hostel</span>
            <span class="brand-divider" aria-hidden="true"></span>
            <span class="reference-label">API reference</span>
        </a>
        <nav class="header-actions" aria-label="API resources">
            <a href="{{ url('/api/health') }}">Health check</a>
            <a href="{{ route('api.postman') }}">Postman collection</a>
            <a class="primary" href="{{ route('api.openapi') }}">OpenAPI YAML ↗</a>
        </nav>
    </header>

    <main>
        <section class="intro">
            <div class="eyebrow">Interactive API documentation</div>
            <h1>Smart Hostel API</h1>
            <p>Explore authentication, hostels, rooms, applications, bookings, payments, and student services.</p>
            <p>Use <strong>Try it out</strong> to send real requests. Sign in with a test account; the returned token is kept in this tab's memory and used for protected API calls until you sign out or reload.</p>
            <div class="auth-note" id="auth-status" role="status">No login token captured. You can also use <strong>Authorize</strong> to enter a bearer token manually.</div>
        </section>
        <div id="swagger-ui"></div>
    </main>

    <script src="https://cdn.jsdelivr.net/npm/swagger-ui-dist@5.17.14/swagger-ui-bundle.js"></script>
    <script src="https://cdn.jsdelivr.net/npm/swagger-ui-dist@5.17.14/swagger-ui-standalone-preset.js"></script>
    <script>
        let bearerToken = null;

        function apiPath(url) {
            return new URL(url, window.location.href).pathname;
        }

        const authStatus = document.getElementById('auth-status');

        window.ui = SwaggerUIBundle({
            url: @json(route('api.openapi')),
            dom_id: '#swagger-ui',
            deepLinking: true,
            displayRequestDuration: true,
            docExpansion: 'list',
            filter: true,
            tryItOutEnabled: true,
            persistAuthorization: false,
            presets: [SwaggerUIBundle.presets.apis, SwaggerUIStandalonePreset],
            layout: 'StandaloneLayout',
            requestInterceptor: function (request) {
                const requestUrl = new URL(request.url, window.location.href);
                const path = requestUrl.pathname;
                request.headers = request.headers || {};

                if (
                    bearerToken &&
                    requestUrl.origin === window.location.origin &&
                    path.includes('/api/v1/') &&
                    !/\/auth\/(login|register)$/.test(path) &&
                    !request.headers.Authorization
                ) {
                    request.headers.Authorization = `Bearer ${bearerToken}`;
                }

                return request;
            },
            responseInterceptor: function (response) {
                const path = apiPath(response.url || '');

                if (path.endsWith('/auth/login') && response.status >= 200 && response.status < 300) {
                    let payload;

                    try {
                        payload = JSON.parse(response.text || '');
                    } catch (error) {
                        console.error('The login response was not valid JSON.', error);
                        return response;
                    }

                    if (payload.data && typeof payload.data.token === 'string') {
                        bearerToken = payload.data.token;
                        authStatus.textContent = 'Login succeeded. Protected requests in this tab will use the returned bearer token.';
                    }
                }

                if (path.endsWith('/auth/logout') && response.status >= 200 && response.status < 300) {
                    bearerToken = null;
                    authStatus.textContent = 'Signed out. Protected requests need a new login or a manually authorized bearer token.';
                }

                return response;
            }
        });
    </script>
</body>
</html>
