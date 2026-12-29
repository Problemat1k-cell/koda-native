// KODA Music — Vercel Serverless Function: api/auth/google.js (Hardened v5.9.2)
// 100% совместимо с api/library.js v2.0 (HMAC koda_app_session_v1 + koda_users + OAuth CSRF state + CSP).
//
// Обязательные переменные в Vercel -> Settings -> Environment Variables:
//   GOOGLE_CLIENT_ID          — из Google Cloud Console (Web application OAuth 2.0)
//   GOOGLE_CLIENT_SECRET      — из Google Cloud Console
//   GOOGLE_REDIRECT_URI       — https://104-143-215-130.sslip.io/koda-api/api/auth/google

import crypto from 'node:crypto';
import { createClient } from '@supabase/supabase-js';

function getSupabase() {
  const url = String(process.env.SUPABASE_URL || '').trim();
  const key = String(process.env.SUPABASE_SERVICE_ROLE_KEY || '').trim();
  if (!url || !key) return null;
  return createClient(url, key);
}

// ТОЧНАЯ копия getSessionSecret() и signAppSessionToken() из api/library.js
function getSessionSecret() {
  const raw = String(
    process.env.TELEGRAM_BOT_TOKEN ||
    process.env.WORKER_SECRET ||
    process.env.SUPABASE_SERVICE_ROLE_KEY ||
    ''
  ).trim();
  return crypto.createHash('sha256').update('koda_app_session_v1:' + raw).digest();
}

function getOAuthStateSecret() {
  return crypto.createHash('sha256').update(getSessionSecret()).update(':google_oauth_state_v1').digest();
}

function issueSignedState() {
  const nonce = crypto.randomBytes(16).toString('base64url');
  const exp = Date.now() + 10 * 60 * 1000;
  const body = `${nonce}.${exp}`;
  const sig = crypto.createHmac('sha256', getOAuthStateSecret()).update(body).digest('base64url');
  return `${body}.${sig}`;
}

function verifySignedState(rawState) {
  try {
    const parts = String(rawState || '').trim().split('.');
    if (parts.length !== 3) return false;
    const [nonce, expStr, sig] = parts;
    if (!nonce || nonce.length < 16) return false;
    const exp = Number(expStr);
    if (!Number.isFinite(exp) || Date.now() > exp) return false;
    const expected = crypto.createHmac('sha256', getOAuthStateSecret()).update(`${nonce}.${expStr}`).digest('base64url');
    const a = Buffer.from(expected, 'utf8');
    const b = Buffer.from(sig, 'utf8');
    return a.length === b.length && crypto.timingSafeEqual(a, b);
  } catch {
    return false;
  }
}

function parseCookie(cookieHeader, name) {
  const raw = String(cookieHeader || '');
  for (const part of raw.split(';')) {
    const idx = part.indexOf('=');
    if (idx === -1) continue;
    const k = part.slice(0, idx).trim();
    if (k === name) return decodeURIComponent(part.slice(idx + 1).trim());
  }
  return '';
}

function timingSafeEqualStr(aRaw, bRaw) {
  const a = Buffer.from(String(aRaw || ''), 'utf8');
  const b = Buffer.from(String(bRaw || ''), 'utf8');
  if (!a.length || a.length !== b.length) return false;
  return crypto.timingSafeEqual(a, b);
}

function signAppSessionToken(user) {
  const payload = {
    id: Number(user.id),
    first_name: String(user.first_name || '').slice(0, 64),
    last_name: String(user.last_name || '').slice(0, 64),
    username: String(user.username || '').replace(/^@+/, '').slice(0, 64),
    photo_url: String(user.photo_url || '').slice(0, 400),
    exp: Date.now() + 365 * 24 * 60 * 60 * 1000
  };
  const b64 = Buffer.from(JSON.stringify(payload), 'utf8').toString('base64url');
  const sig = crypto.createHmac('sha256', getSessionSecret()).update(b64).digest('base64url');
  return `${b64}.${sig}`;
}

function stableNumericIdFromGoogleSub(sub) {
  const hex = crypto.createHash('sha256').update(`google:${sub}`).digest('hex').slice(0, 10);
  const num = parseInt(hex, 16) % 90000000000;
  return 900000000000 + num;
}

function escapeHtml(str) {
  return String(str || '')
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;');
}

function setSecurityHeaders(res, scriptNonce = '') {
  res.setHeader('Cache-Control', 'no-store, no-cache, must-revalidate');
  res.setHeader('Pragma', 'no-cache');
  res.setHeader('X-Content-Type-Options', 'nosniff');
  res.setHeader('X-Frame-Options', 'DENY');
  res.setHeader('Referrer-Policy', 'no-referrer');
  const scriptSrc = scriptNonce ? `'nonce-${scriptNonce}'` : "'none'";
  res.setHeader(
    'Content-Security-Policy',
    `default-src 'none'; style-src 'unsafe-inline'; script-src ${scriptSrc}; form-action 'none'; frame-ancestors 'none'; base-uri 'none'`
  );
}

function renderResultPage({ title, subtitle, deepLink, error, scriptNonce = '' }) {
  const safeDeep = escapeHtml(deepLink || '');
  return `<!doctype html>
<html lang="ru">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width,initial-scale=1" />
  <title>KODA Music · Google ID</title>
  <style>
    body { margin:0; min-height:100vh; display:flex; align-items:center; justify-content:center;
      background:#08090c; color:#fff; font-family:-apple-system,BlinkMacSystemFont,Segoe UI,Roboto,sans-serif; padding:24px; }
    .card { width:100%; max-width:380px; background:rgba(255,255,255,0.06); border:1px solid rgba(255,255,255,0.12);
      border-radius:24px; padding:28px 24px; text-align:center; backdrop-filter:blur(24px); }
    .logo { font-size:13px; letter-spacing:4px; font-weight:800; opacity:0.65; margin-bottom:16px; }
    h1 { font-size:21px; margin:0 0 8px; font-weight:700; }
    p { font-size:14px; color:rgba(255,255,255,0.68); margin:0 0 22px; line-height:1.45; word-break:break-word; }
    a.btn { display:block; padding:14px 18px; border-radius:14px; background:#fff; color:#000;
      font-weight:700; text-decoration:none; font-size:15px; }
    .err { color:#ff6b7a; }
  </style>
</head>
<body>
  <div class="card">
    <div class="logo">KODA MUSIC</div>
    <h1>${escapeHtml(title)}</h1>
    <p class="${error ? 'err' : ''}">${escapeHtml(subtitle)}</p>
    ${deepLink ? `<a class="btn" href="${safeDeep}">Открыть KODA Music</a>
    <script nonce="${escapeHtml(scriptNonce)}">setTimeout(function(){ window.location.href = ${JSON.stringify(deepLink)}; }, 120);</script>` : ''}
  </div>
</body>
</html>`;
}

export default async function handler(req, res) {
  setSecurityHeaders(res);

  const clientId = String(process.env.GOOGLE_CLIENT_ID || '').trim();
  const clientSecret = String(process.env.GOOGLE_CLIENT_SECRET || '').trim();
  const redirectUri = String(
    process.env.GOOGLE_REDIRECT_URI ||
    `https://${req.headers.host}/api/auth/google`
  ).trim();

  if (!clientId || !clientSecret) {
    res.status(500).setHeader('Content-Type', 'text/html; charset=utf-8').send(
      renderResultPage({
        title: 'Вход через Google не настроен',
        subtitle: 'Добавьте GOOGLE_CLIENT_ID и GOOGLE_CLIENT_SECRET в Vercel → Settings → Environment Variables и сделайте Redeploy.',
        error: true
      })
    );
    return;
  }

  let code = req.query?.code;
  let error = req.query?.error;
  let state = req.query?.state;
  if ((!code || !state) && !error && req.url) {
    try {
      const parsed = new URL(req.url, `https://${req.headers.host || 'localhost'}`);
      code = code || parsed.searchParams.get('code') || undefined;
      error = error || parsed.searchParams.get('error') || undefined;
      state = state || parsed.searchParams.get('state') || undefined;
    } catch {}
  }

  // Шаг 1: выдать HMAC-подписанный state + HttpOnly cookie (защита от OAuth CSRF) и редирект в Google
  if (!code && !error) {
    const signedState = issueSignedState();
    res.setHeader(
      'Set-Cookie',
      `koda_g_state=${encodeURIComponent(signedState)}; Max-Age=600; Path=/; HttpOnly; Secure; SameSite=Lax`
    );
    const authUrl = new URL('https://accounts.google.com/o/oauth2/v2/auth');
    authUrl.searchParams.set('client_id', clientId);
    authUrl.searchParams.set('redirect_uri', redirectUri);
    authUrl.searchParams.set('response_type', 'code');
    authUrl.searchParams.set('scope', 'openid email profile');
    authUrl.searchParams.set('prompt', 'select_account');
    authUrl.searchParams.set('state', signedState);
    res.setHeader('Location', authUrl.toString());
    res.status(302).end();
    return;
  }

  // Всегда очищать одноразовую CSRF-cookie на callback
  res.setHeader('Set-Cookie', 'koda_g_state=; Max-Age=0; Path=/; HttpOnly; Secure; SameSite=Lax');

  if (error) {
    res.status(400).setHeader('Content-Type', 'text/html; charset=utf-8').send(
      renderResultPage({
        title: 'Вход отменён',
        subtitle: 'Авторизация Google была отменена или отклонена.',
        error: true
      })
    );
    return;
  }

  // Проверка OAuth CSRF state (HMAC-подпись + совпадение с HttpOnly cookie)
  const cookieState = parseCookie(req.headers.cookie, 'koda_g_state');
  const stateValid = Boolean(cookieState) && verifySignedState(state) && timingSafeEqualStr(cookieState, state);
  if (!stateValid) {
    res.status(400).setHeader('Content-Type', 'text/html; charset=utf-8').send(
      renderResultPage({
        title: 'Сессия входа устарела',
        subtitle: 'Откройте вход через Google заново из приложения KODA Music.',
        error: true
      })
    );
    return;
  }

  try {
    // Шаг 2: обмен authorization code на access_token
    const tokenResp = await fetch('https://oauth2.googleapis.com/token', {
      method: 'POST',
      headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
      body: new URLSearchParams({
        code: String(code),
        client_id: clientId,
        client_secret: clientSecret,
        redirect_uri: redirectUri,
        grant_type: 'authorization_code'
      }).toString()
    });
    const tokenData = await tokenResp.json();
    if (!tokenResp.ok || !tokenData.access_token) {
      throw new Error('token_exchange_failed');
    }

    // Шаг 3: загрузка профиля пользователя из Google
    const userResp = await fetch('https://www.googleapis.com/oauth2/v3/userinfo', {
      headers: { Authorization: `Bearer ${tokenData.access_token}` }
    });
    const gUser = await userResp.json();
    if (!userResp.ok || !gUser.sub) {
      throw new Error('userinfo_failed');
    }

    const numericId = stableNumericIdFromGoogleSub(gUser.sub);
    const firstName = String(gUser.given_name || gUser.name || 'Listener').trim().slice(0, 64);
    const lastName = String(gUser.family_name || '').trim().slice(0, 64);
    const fullName = String(gUser.name || [firstName, lastName].filter(Boolean).join(' ') || 'KODA Listener').trim().slice(0, 64);
    const emailPrefix = String(gUser.email || '').split('@')[0].replace(/[^a-zA-Z0-9_]/g, '').slice(0, 18);
    const rawUsername = `${emailPrefix || 'user'}_${String(numericId).slice(-4)}`;
    const avatarUrl = String(gUser.picture || '').startsWith('https://') ? String(gUser.picture).slice(0, 400) : '';

    // Шаг 4: создать запись в koda_users (если ещё нет) без перезаписи уже настроенного профиля
    const supabase = getSupabase();
    let existingRow = null;
    if (supabase) {
      await supabase.from('koda_users').upsert({
        tg_id: numericId,
        username: `@${rawUsername}`,
        display_name: fullName,
        avatar_url: avatarUrl,
        updated_at: new Date().toISOString()
      }, { onConflict: 'tg_id', ignoreDuplicates: true });

      const { data } = await supabase
        .from('koda_users')
        .select('display_name, username, avatar_url')
        .eq('tg_id', numericId)
        .maybeSingle();
      existingRow = data || null;
    }

    // Шаг 5: подписать точно такой же сессионный токен, как в api/library.js -> verifyAppSessionToken()
    const mergedUser = {
      id: numericId,
      first_name: existingRow?.display_name || firstName,
      last_name: existingRow?.display_name ? '' : lastName,
      username: String(existingRow?.username || rawUsername).replace(/^@+/, ''),
      photo_url: existingRow?.avatar_url || avatarUrl
    };
    const sessionToken = signAppSessionToken(mergedUser);
    const shownName = existingRow?.display_name || fullName;
    const deepLink = `koda://auth?token=${encodeURIComponent(sessionToken)}`;
    const scriptNonce = crypto.randomBytes(16).toString('base64');

    setSecurityHeaders(res, scriptNonce);
    res.status(200).setHeader('Content-Type', 'text/html; charset=utf-8').send(
      renderResultPage({
        title: `Добро пожаловать, ${shownName}`,
        subtitle: 'Возвращаем вас в KODA Music и синхронизируем медиатеку...',
        deepLink,
        scriptNonce
      })
    );
  } catch (e) {
    console.error('[koda_google_auth] error:', e?.message || e);
    res.status(500).setHeader('Content-Type', 'text/html; charset=utf-8').send(
      renderResultPage({
        title: 'Не удалось войти через Google',
        subtitle: 'Попробуйте ещё раз через пару секунд.',
        error: true
      })
    );
  }
}
