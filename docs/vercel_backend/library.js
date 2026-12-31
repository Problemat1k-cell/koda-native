// KODA Library API v2.0 · KODA v6.7.0 (Friend Requests & Notifications, Curated Animated Stickers & GIFs, Redesigned UI)
import crypto from 'node:crypto';
import { createClient } from '@supabase/supabase-js';

const SYSTEM_ROW_ID = 0;

function getSupabase() {
  const url = String(process.env.SUPABASE_URL || '').trim();
  const key = String(process.env.SUPABASE_SERVICE_ROLE_KEY || '').trim();
  if (!url || !key) return null;
  return createClient(url, key);
}

function getAudioBucket() {
  return String(process.env.SUPABASE_AUDIO_BUCKET || 'koda-tracks').trim();
}

function getAdminConfig() {
  const raw = [
    process.env.ADMIN_TG_ID,
    process.env.ADMIN_TG_IDS,
    process.env.ADMIN_ID,
    process.env.NEXT_PUBLIC_ADMIN_TG_ID,
    process.env.VITE_ADMIN_TG_ID,
    process.env.ADMIN_USERNAME
  ].filter(Boolean).join(',');

  const ids = [];
  const usernames = [];
  if (raw) {
    for (const part of raw.split(/[\s,;]+/)) {
      const cleaned = part.replace(/^["']|["']$/g, '').trim();
      if (!cleaned) continue;
      if (/^\d+$/.test(cleaned)) {
        const n = Number(cleaned);
        if (Number.isFinite(n) && n > 0 && !ids.includes(n)) ids.push(n);
      } else {
        const u = cleaned.replace(/^@+/, '').toLowerCase();
        if (u && !usernames.includes(u)) usernames.push(u);
      }
    }
  }
  return { ids, usernames, configured: ids.length > 0 || usernames.length > 0 };
}

function isAdminUser(tgUser) {
  if (!tgUser) return false;
  const cfg = getAdminConfig();
  if (!cfg.configured) return false;
  const idNum = Number(tgUser.id || 0);
  if (idNum > 0 && cfg.ids.includes(idNum)) return true;
  const uname = String(tgUser.username || '').replace(/^@+/, '').toLowerCase();
  if (uname && cfg.usernames.includes(uname)) return true;
  return false;
}

function timingSafeEqualStr(aRaw, bRaw) {
  const a = Buffer.from(String(aRaw || ''), 'utf8');
  const b = Buffer.from(String(bRaw || ''), 'utf8');
  if (!a.length || a.length !== b.length) return false;
  return crypto.timingSafeEqual(a, b);
}

function sanitizeSafeUrl(raw, maxLen = 500) {
  const s = String(raw || '').trim();
  if (!s) return '';
  try {
    const u = new URL(s);
    if (u.protocol !== 'https:' && u.protocol !== 'http:') return '';
    return u.toString().slice(0, maxLen);
  } catch {
    return '';
  }
}

function sanitizeMediaOrImageUrl(raw, maxDataLen = 650000) {
  const s = String(raw || '').trim();
  if (!s) return '';
  if (/^data:image\/(?:jpeg|jpg|png|webp|gif);base64,[A-Za-z0-9+/=]+$/i.test(s)) {
    return s.length <= maxDataLen ? s : '';
  }
  return sanitizeSafeUrl(s, 600);
}

function sanitizeProfileCustom(payload) {
  if (!payload || typeof payload !== 'object') return {};
  const cleanHex = (v) => {
    const s = String(v || '').trim();
    return /^#?[0-9a-fA-F]{6}$/.test(s) ? (s.startsWith('#') ? s : '#' + s) : '';
  };
  const rawShow = Array.isArray(payload.showcase_items) ? payload.showcase_items : (Array.isArray(payload.showcaseItems) ? payload.showcaseItems : null);
  const showcaseItems = rawShow
    ? rawShow.slice(0, 3).map(it => {
        if (!it || typeof it !== 'object') return null;
        return {
          type: String(it.type || 'playlist').slice(0, 24),
          id: String(it.id || '').slice(0, 120),
          title: String(it.title || '').slice(0, 80),
          subtitle: String(it.subtitle || '').slice(0, 80),
          cover: sanitizeMediaOrImageUrl(it.cover || '', 240000)
        };
      }).filter(Boolean)
    : undefined;

  const out = {};
  if (payload.status_text !== undefined || payload.statusText !== undefined) {
    out.status_text = String(payload.status_text ?? payload.statusText ?? '').trim().slice(0, 80);
  }
  if (payload.profile_bg_url !== undefined || payload.profileBgUrl !== undefined) {
    out.profile_bg_url = sanitizeMediaOrImageUrl(payload.profile_bg_url ?? payload.profileBgUrl ?? '', 450000);
  }
  if (payload.header_style !== undefined || payload.headerStyle !== undefined) {
    const hs = String(payload.header_style ?? payload.headerStyle ?? 'avatar').trim();
    out.header_style = ['avatar', 'large', 'banner', 'centered'].includes(hs) ? hs : 'avatar';
  }
  if (payload.nick_font !== undefined || payload.nickFont !== undefined) {
    const nf = String(payload.nick_font ?? payload.nickFont ?? 'default').trim();
    out.nick_font = ['default', 'mono', 'italic', 'wide', 'thin', 'heavy'].includes(nf) ? nf : 'default';
  }
  if (payload.nick_effect !== undefined || payload.nickEffect !== undefined) {
    const ne = String(payload.nick_effect ?? payload.nickEffect ?? 'none').trim();
    out.nick_effect = ['none', 'shimmer', 'lime', 'neon', 'highlight', '3d', 'retro'].includes(ne) ? ne : 'none';
  }
  if (payload.profile_accent !== undefined || payload.profileAccentHex !== undefined) {
    out.profile_accent = cleanHex(payload.profile_accent ?? payload.profileAccentHex ?? '');
  }
  if (payload.tg_link !== undefined || payload.tgLink !== undefined) {
    out.tg_link = String(payload.tg_link ?? payload.tgLink ?? '').trim().slice(0, 120);
  }
  if (payload.discord_handle !== undefined || payload.discordHandle !== undefined) {
    out.discord_handle = String(payload.discord_handle ?? payload.discordHandle ?? '').trim().slice(0, 80);
  }
  if (payload.custom_link !== undefined || payload.customLink !== undefined) {
    out.custom_link = String(payload.custom_link ?? payload.customLink ?? '').trim().slice(0, 200);
  }
  if (showcaseItems !== undefined) {
    out.showcase_items = showcaseItems;
  }
  const rawQuote = payload.pinned_quote !== undefined ? payload.pinned_quote : payload.pinnedQuote;
  if (rawQuote !== undefined) {
    if (rawQuote && typeof rawQuote === 'object' && Array.isArray(rawQuote.lines) && rawQuote.lines.length) {
      out.pinned_quote = {
        lines: rawQuote.lines.map(l => String(l || '').trim().slice(0, 140)).filter(Boolean).slice(0, 4),
        track_title: String(rawQuote.track_title || rawQuote.trackTitle || '').trim().slice(0, 120),
        track_artist: String(rawQuote.track_artist || rawQuote.trackArtist || '').trim().slice(0, 120),
        track_cover: sanitizeSafeUrl(rawQuote.track_cover || rawQuote.trackCover || '', 500)
      };
    } else {
      out.pinned_quote = null;
    }
  }
  return out;
}

function sanitizeClientTastePatch(rawPatch) {
  if (!rawPatch || typeof rawPatch !== 'object' || Array.isArray(rawPatch)) return {};
  // SECURITY: Strict allowlist! Blocks privilege escalation via `artist_verification`, `friend_ids`, etc.
  const out = {};
  if (rawPatch.koda_cloud_state && typeof rawPatch.koda_cloud_state === 'object' && !Array.isArray(rawPatch.koda_cloud_state)) {
    const serialized = JSON.stringify(rawPatch.koda_cloud_state);
    if (serialized.length <= 220000) {
      out.koda_cloud_state = rawPatch.koda_cloud_state;
    }
  }
  if (Array.isArray(rawPatch.preferred_genres)) {
    out.preferred_genres = rawPatch.preferred_genres.map(g => String(g || '').slice(0, 40)).filter(Boolean).slice(0, 20);
  }
  if (rawPatch.wave_prefs && typeof rawPatch.wave_prefs === 'object' && !Array.isArray(rawPatch.wave_prefs)) {
    const s = JSON.stringify(rawPatch.wave_prefs);
    if (s.length <= 16000) out.wave_prefs = rawPatch.wave_prefs;
  }
  if (rawPatch.handoff && typeof rawPatch.handoff === 'object' && !Array.isArray(rawPatch.handoff)) {
    const h = rawPatch.handoff;
    const hStr = JSON.stringify(h);
    if (hStr.length <= 45000 && typeof h.device_id === 'string' && h.device_id.length >= 4 && h.track && typeof h.track === 'object') {
      const compactTr = compactTrackForMirror(h.track);
      if (compactTr) {
        out.handoff = {
          device_id: String(h.device_id).slice(0, 64),
          device_name: String(h.device_name || 'Другое устройство').slice(0, 48),
          context_label: String(h.context_label || 'Моя волна').slice(0, 80),
          position_sec: Math.max(0, Math.min(86400, Math.round(Number(h.position_sec || 0)))),
          queue_index: Math.max(0, Math.min(14, Math.round(Number(h.queue_index || 0)))),
          updated_at: Number(h.updated_at || Date.now()),
          track: compactTr,
          queue: Array.isArray(h.queue) ? h.queue.map(compactTrackForMirror).filter(Boolean).slice(0, 15) : [compactTr]
        };
      }
    }
  }
  return out;
}

function sanitizeClientSettings(rawSettings) {
  if (!rawSettings || typeof rawSettings !== 'object' || Array.isArray(rawSettings)) return {};
  const serialized = JSON.stringify(rawSettings);
  if (serialized.length > 260000) return {};
  return rawSettings;
}

function verifyTelegramInitData(initData, botTokenRaw) {
  if (!initData || !String(initData).trim()) {
    return { user: null, reason: 'no_init_data' };
  }
  try {
    const params = new URLSearchParams(String(initData));
    const rawUser = params.get('user');
    const parsedUser = rawUser ? JSON.parse(rawUser) : null;
    if (!parsedUser || !parsedUser.id) {
      return { user: null, reason: 'no_user_in_init_data' };
    }

    const botToken = String(botTokenRaw || '').trim().replace(/^["']|["']$/g, '');
    if (!botToken) {
      // SECURITY: Fail-closed! Never accept unsigned Telegram initData if bot token is missing.
      return { user: null, reason: 'bot_token_not_configured' };
    }

    const authDate = Number(params.get('auth_date') || 0);
    const nowSec = Math.floor(Date.now() / 1000);
    if (!Number.isFinite(authDate) || authDate <= 0 || (nowSec - authDate) > 86400 || (authDate - nowSec) > 300) {
      return { user: null, reason: 'init_data_expired' };
    }

    const hash = params.get('hash');
    if (!hash || !/^[0-9a-f]{64}$/i.test(hash)) return { user: null, reason: 'no_hash' };
    params.delete('hash');

    const checkString = [...params.entries()]
      .sort(([a], [b]) => a.localeCompare(b))
      .map(([k, v]) => `${k}=${v}`)
      .join('\n');

    const secretKey = crypto
      .createHmac('sha256', 'WebAppData')
      .update(botToken)
      .digest();

    const computedHash = crypto
      .createHmac('sha256', secretKey)
      .update(checkString)
      .digest('hex');

    const a = Buffer.from(computedHash, 'hex');
    const b = Buffer.from(hash, 'hex');
    if (a.length !== b.length || !crypto.timingSafeEqual(a, b)) {
      return { user: null, reason: 'bad_hash' };
    }

    return { user: parsedUser, reason: 'ok' };
  } catch {
    return { user: null, reason: 'parse_error' };
  }
}

function getSessionSecret() {
  const raw = String(process.env.TELEGRAM_BOT_TOKEN || process.env.WORKER_SECRET || process.env.SUPABASE_SERVICE_ROLE_KEY || '').trim();
  return crypto.createHash('sha256').update('koda_app_session_v1:' + raw).digest();
}

function getLinkTokenSecret() {
  return crypto.createHash('sha256').update(getSessionSecret()).update(':koda_account_link_v1').digest();
}

function signAccountLinkToken(tgId) {
  const nonce = crypto.randomBytes(12).toString('base64url');
  const exp = Date.now() + 10 * 60 * 1000;
  const body = `${Number(tgId)}.${exp}.${nonce}`;
  const sig = crypto.createHmac('sha256', getLinkTokenSecret()).update(body).digest('base64url');
  return `${body}.${sig}`;
}

async function mergeSecondaryAccountIntoPrimary(supabase, secondaryId, primaryId, primaryFallbackUser = null) {
  if (!Number.isFinite(secondaryId) || !Number.isFinite(primaryId) || secondaryId <= 0 || primaryId <= 0 || secondaryId === primaryId) {
    return;
  }
  try {
    const [secUserRes, priUserRes, secLikes, secPls] = await Promise.all([
      supabase.from('koda_users').select('*').eq('tg_id', secondaryId).maybeSingle(),
      supabase.from('koda_users').select('*').eq('tg_id', primaryId).maybeSingle(),
      fetchAllLikesForUser(supabase, secondaryId, 1000),
      supabase.from('koda_playlists').select('*').eq('tg_id', secondaryId).limit(40)
    ]);

    const secTracks = (secLikes || []).map(r => r.track_data).filter(Boolean);
    if (secTracks.length) {
      await bulkUpsertLikes(supabase, primaryId, secTracks);
    }

    for (const pl of (secPls.data || [])) {
      if (!pl || !pl.id) continue;
      const copyId = `${pl.id}_m${String(primaryId).slice(-4)}`.slice(0, 118);
      await safeUpsertPlaylist(supabase, primaryId, { ...pl, id: copyId });
    }

    const secTp = secUserRes.data?.taste_profile || {};
    const priTp = priUserRes.data?.taste_profile || {};
    const mergedFavs = [];
    const seenFav = new Set();
    for (const a of [...(Array.isArray(priTp.favorite_artists) ? priTp.favorite_artists : []), ...(Array.isArray(secTp.favorite_artists) ? secTp.favorite_artists : [])]) {
      const n = (typeof a === 'string' ? a : a?.name || '').trim().toLowerCase();
      if (n && !seenFav.has(n)) { seenFav.add(n); mergedFavs.push(a); }
    }
    const mergedFriends = [...new Set([
      ...(Array.isArray(priTp.friend_ids) ? priTp.friend_ids.map(Number) : []),
      ...(Array.isArray(secTp.friend_ids) ? secTp.friend_ids.map(Number) : [])
    ].filter(id => id > 0 && id !== primaryId && id !== secondaryId))].slice(0, 100);

    const priCloud = priTp.koda_cloud_state && typeof priTp.koda_cloud_state === 'object' ? priTp.koda_cloud_state : null;
    const secCloud = secTp.koda_cloud_state && typeof secTp.koda_cloud_state === 'object' ? secTp.koda_cloud_state : null;
    let mergedCloud = priCloud || secCloud || undefined;
    if (priCloud && secCloud) {
      const hist = [...(Array.isArray(priCloud.history) ? priCloud.history : []), ...(Array.isArray(secCloud.history) ? secCloud.history : [])];
      hist.sort((a, b) => Number(b?.playedAtMs || 0) - Number(a?.playedAtMs || 0));
      mergedCloud = { ...secCloud, ...priCloud, history: hist.slice(0, 220), updated_at: Date.now() };
    }

    const nextPriTp = {
      ...priTp,
      favorite_artists: mergedFavs.slice(0, 80),
      friend_ids: mergedFriends,
      ...(mergedCloud ? { koda_cloud_state: mergedCloud } : {}),
      linked_google: priTp.linked_google || (secondaryId >= 900000000000 ? { id: secondaryId, linked_at: Date.now() } : undefined)
    };
    const priDisplay = priUserRes.data?.display_name ||
      [primaryFallbackUser?.first_name, primaryFallbackUser?.last_name].filter(Boolean).join(' ').trim() ||
      secUserRes.data?.display_name ||
      'KODA Listener';
    const priUname = priUserRes.data?.username ||
      (primaryFallbackUser?.username ? `@${String(primaryFallbackUser.username).replace(/^@+/, '')}` : (secUserRes.data?.username || ''));
    const priAvatar = priUserRes.data?.avatar_url || primaryFallbackUser?.photo_url || secUserRes.data?.avatar_url || '';

    await supabase.from('koda_users').upsert({
      tg_id: primaryId,
      display_name: priDisplay,
      username: priUname,
      avatar_url: priAvatar,
      taste_profile: nextPriTp,
      updated_at: new Date().toISOString()
    }, { onConflict: 'tg_id' });
  } catch (e) {
    console.error('[koda_library] merge accounts warning:', e?.message || e);
  }
}

function normalizeJamRoom(room) {
  if (!room || typeof room !== 'object') return null;
  const members = Array.isArray(room.members) ? room.members : [];
  const lr = room.last_reaction && typeof room.last_reaction === 'object' ? room.last_reaction : null;
  return {
    code: String(room.code || ''),
    host_tg_id: Number(room.host_tg_id || 0),
    host_name: String(room.host_name || 'Слушатель KODA'),
    host_avatar: String(room.host_avatar || '').slice(0, 400),
    title: String(room.title || 'Совместный эфир'),
    is_public: room.is_public === true,
    max_members: Math.max(2, Math.min(16, Number(room.max_members || 8))),
    track: room.track || null,
    queue: Array.isArray(room.queue) ? room.queue.slice(0, 20) : [],
    queue_index: Number(room.queue_index || 0),
    position_sec: Number(room.position_sec || 0),
    is_playing: Boolean(room.is_playing),
    rev: Number(room.rev || 1),
    updated_at: Number(room.updated_at || Date.now()),
    last_reaction: lr ? {
      id: String(lr.id || ''),
      sender_tg_id: Number(lr.sender_tg_id || 0),
      sender_name: String(lr.sender_name || '').slice(0, 48),
      color_hex: String(lr.color_hex || '#C5FB06').slice(0, 12),
      lyric_line: String(lr.lyric_line || '').slice(0, 140),
      ts: Number(lr.ts || 0)
    } : null,
    members: members.slice(0, 16).map(m => ({
      tg_id: Number(m.tg_id || 0),
      name: String(m.name || 'Слушатель').slice(0, 48),
      avatar_url: String(m.avatar_url || '').slice(0, 400),
      last_seen: Number(m.last_seen || 0)
    }))
  };
}

function escapeHtml(raw) {
  return String(raw || '')
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;')
    .replace(/'/g, '&#39;');
}

function renderKodaShareHtml({ kindLabel, title, subtitle, meta, imageUrl, deepLink, tracksHtml = '' }) {
  const safeTitle = escapeHtml(title);
  const safeSub = escapeHtml(subtitle);
  const safeMeta = escapeHtml(meta);
  const safeKind = escapeHtml(kindLabel);
  const safeImg = sanitizeSafeUrl(imageUrl, 600);
  const safeDeep = escapeHtml(deepLink);
  const ogImg = safeImg || 'https://koda-app-otv7.vercel.app/icon.png';

  return `<!doctype html>
<html lang="ru">
<head>
<meta charset="utf-8"/>
<meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover"/>
<title>${safeTitle} — KODA Music</title>
<meta property="og:site_name" content="KODA Music"/>
<meta property="og:title" content="${safeTitle}"/>
<meta property="og:description" content="${safeSub}${safeMeta ? ' · ' + safeMeta : ''}"/>
<meta property="og:image" content="${escapeHtml(ogImg)}"/>
<meta name="twitter:card" content="summary_large_image"/>
<meta name="theme-color" content="#07080B"/>
<style>
  *{box-sizing:border-box;margin:0;padding:0}
  body{min-height:100vh;background:#07080B;color:#F5F7FA;font-family:-apple-system,BlinkMacSystemFont,'SF Pro Display','Inter',sans-serif;display:flex;align-items:center;justify-content:center;padding:24px;overflow-x:hidden;position:relative}
  .bg-orb{position:fixed;inset:0;background:radial-gradient(circle at 20% 15%,rgba(197,251,6,.18),transparent 45%),radial-gradient(circle at 80% 85%,rgba(123,155,255,.16),transparent 48%);pointer-events:none}
  .card{position:relative;width:100%;max-width:420px;background:rgba(18,20,27,.86);backdrop-filter:blur(28px);-webkit-backdrop-filter:blur(28px);border:1px solid rgba(255,255,255,.12);border-radius:30px;padding:26px;box-shadow:0 28px 80px rgba(0,0,0,.65);text-align:center}
  .brand{display:inline-flex;align-items:center;gap:8px;padding:6px 12px;border-radius:999px;background:rgba(197,251,6,.12);border:1px solid rgba(197,251,6,.36);color:#C5FB06;font-size:11px;font-weight:800;letter-spacing:1.6px;text-transform:uppercase;margin-bottom:20px}
  .art{width:152px;height:152px;margin:0 auto 18px;border-radius:${kindLabel === 'ПРОФИЛЬ KODA' ? '50%' : '22px'};object-fit:cover;display:block;border:2px solid rgba(255,255,255,.16);box-shadow:0 16px 40px rgba(0,0,0,.55);background:#151822}
  .art-ph{width:152px;height:152px;margin:0 auto 18px;border-radius:${kindLabel === 'ПРОФИЛЬ KODA' ? '50%' : '22px'};display:flex;align-items:center;justify-content:center;font-size:52px;font-weight:800;color:#C5FB06;background:linear-gradient(135deg,#1A1E2A,#0E1016);border:1px solid rgba(255,255,255,.14)}
  h1{font-size:24px;font-weight:800;line-height:1.18;letter-spacing:-.5px;margin-bottom:6px;word-break:break-word}
  .sub{font-size:14.5px;color:rgba(255,255,255,.68);margin-bottom:6px}
  .meta{font-size:12px;color:#C5FB06;font-weight:600;margin-bottom:20px}
  .tracks{text-align:left;background:rgba(255,255,255,.04);border:1px solid rgba(255,255,255,.08);border-radius:18px;padding:12px 14px;margin-bottom:20px}
  .tr{display:flex;align-items:center;gap:10px;padding:6px 0;border-bottom:1px solid rgba(255,255,255,.06)}
  .tr:last-child{border-bottom:none}
  .tr-num{font-size:11px;font-weight:700;color:rgba(255,255,255,.4);width:18px}
  .tr-info{min-width:0;flex:1}
  .tr-t{font-size:13.5px;font-weight:700;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
  .tr-a{font-size:11.5px;color:rgba(255,255,255,.55);white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
  .btn{display:flex;align-items:center;justify-content:center;width:100%;height:52px;border-radius:16px;background:#C5FB06;color:#08090C;font-size:15.5px;font-weight:800;text-decoration:none;box-shadow:0 10px 28px rgba(197,251,6,.28);margin-bottom:10px}
  .hint{font-size:12px;color:rgba(255,255,255,.42);line-height:1.45}
</style>
</head>
<body>
<div class="bg-orb"></div>
<div class="card">
  <div class="brand">KODA · ${safeKind}</div>
  ${safeImg ? `<img class="art" src="${escapeHtml(safeImg)}" alt=""/>` : `<div class="art-ph">K</div>`}
  <h1>${safeTitle}</h1>
  ${safeSub ? `<div class="sub">${safeSub}</div>` : ''}
  ${safeMeta ? `<div class="meta">${safeMeta}</div>` : ''}
  ${tracksHtml}
  <a class="btn" id="openBtn" href="${safeDeep}">Открыть в KODA Music</a>
  <div class="hint">Если приложение KODA установлено на устройстве, оно откроется автоматически.</div>
</div>
<script>
  setTimeout(function(){ window.location.href = ${JSON.stringify(deepLink).replace(/</g, '\\u003c')}; }, 120);
</script>
</body>
</html>`;
}

function dmThreadKey(a, b) {
  const n1 = Math.min(Number(a), Number(b));
  const n2 = Math.max(Number(a), Number(b));
  return `${n1}_${n2}`;
}

function pruneJamRooms(rawRooms, now) {
  const out = {};
  if (!rawRooms || typeof rawRooms !== 'object') return out;
  for (const [code, room] of Object.entries(rawRooms)) {
    if (!room || typeof room !== 'object') continue;
    if ((now - Number(room.updated_at || 0)) > 6 * 60 * 60 * 1000) continue;
    out[code] = room;
  }
  const keys = Object.keys(out);
  if (keys.length > 60) {
    keys.sort((a, b) => Number(out[b].updated_at || 0) - Number(out[a].updated_at || 0));
    for (const oldK of keys.slice(60)) delete out[oldK];
  }
  return out;
}

async function translateLyricsLinesToRu(lines) {
  const clean = (Array.isArray(lines) ? lines : [])
    .map(s => String(s || '').trim().slice(0, 220))
    .slice(0, 140);
  if (!clean.length) return [];

  const out = new Array(clean.length).fill('');
  // Translate in chunks of ~18 lines so URL length stays well under limits
  for (let i = 0; i < clean.length; i += 18) {
    const chunk = clean.slice(i, i + 18);
    const nonEmptyIndices = [];
    const nonEmptyTexts = [];
    for (let j = 0; j < chunk.length; j++) {
      if (chunk[j].length > 0 && !/^[\s♪•·—-]+$/.test(chunk[j])) {
        nonEmptyIndices.push(i + j);
        nonEmptyTexts.push(chunk[j]);
      }
    }
    if (!nonEmptyTexts.length) continue;
    try {
      const joined = nonEmptyTexts.join('\n');
      const url = 'https://translate.googleapis.com/translate_a/single?client=gtx&sl=auto&tl=ru&dt=t&q=' + encodeURIComponent(joined);
      const resp = await fetch(url, {
        headers: { 'User-Agent': 'Mozilla/5.0 (compatible; KODA-Music/6.0)' }
      });
      if (!resp.ok) continue;
      const data = await resp.json();
      if (Array.isArray(data) && Array.isArray(data[0])) {
        const fullTranslated = data[0].map(seg => (Array.isArray(seg) ? String(seg[0] || '') : '')).join('');
        const splitLines = fullTranslated.split(/\r?\n/);
        for (let k = 0; k < nonEmptyIndices.length; k++) {
          if (splitLines[k] !== undefined) {
            out[nonEmptyIndices[k]] = String(splitLines[k]).trim();
          }
        }
      }
    } catch {}
  }
  return out;
}

function getBotInternalSecret() {
  const tok = String(process.env.TELEGRAM_BOT_TOKEN || process.env.BOT_TOKEN || '').trim();
  if (!tok) return '';
  return crypto.createHash('sha256').update('koda_bot_internal_v1:' + tok).digest('hex');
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

function verifyAppSessionToken(tokenRaw) {
  try {
    const clean = String(tokenRaw || '').trim().replace(/^koda_sess:/i, '');
    const parts = clean.split('.');
    if (parts.length !== 2) return { user: null, reason: 'bad_session_format' };
    const [b64, sig] = parts;
    const expected = crypto.createHmac('sha256', getSessionSecret()).update(b64).digest('base64url');
    const a = Buffer.from(expected, 'utf8');
    const b = Buffer.from(sig, 'utf8');
    if (a.length !== b.length || !crypto.timingSafeEqual(a, b)) {
      return { user: null, reason: 'bad_session_sig' };
    }
    const payload = JSON.parse(Buffer.from(b64, 'base64url').toString('utf8'));
    if (!payload || !payload.id || (payload.exp && Date.now() > Number(payload.exp))) {
      return { user: null, reason: 'session_expired' };
    }
    return {
      user: {
        id: Number(payload.id),
        first_name: payload.first_name || '',
        last_name: payload.last_name || '',
        username: payload.username || '',
        photo_url: payload.photo_url || ''
      },
      reason: 'session_ok'
    };
  } catch {
    return { user: null, reason: 'session_parse_error' };
  }
}

const DEFAULT_SYSTEM_SETTINGS = {
  maintenance: false,
  maintenance_title: 'Технические работы',
  maintenance_message: 'Обновляем KODA Music — улучшаем звук и добавляем новые функции. Скоро вернёмся!',
  maintenance_eta: 'Ориентировочно 15–30 минут',
  auto_approve_tracks: false,
  hideFromSearch: true
};

async function getSystemRow(supabase) {
  const { data } = await supabase
    .from('koda_users')
    .select('settings, taste_profile')
    .eq('tg_id', SYSTEM_ROW_ID)
    .maybeSingle();

  const envMaint = String(process.env.MAINTENANCE_MODE || '').trim().toLowerCase();
  const envMaintOn = envMaint === '1' || envMaint === 'true' || envMaint === 'on';

  const settings = {
    ...DEFAULT_SYSTEM_SETTINGS,
    ...(data?.settings || {})
  };
  if (envMaintOn) settings.maintenance = true;

  const tp = data?.taste_profile || {};
  const releases = Array.isArray(tp.releases) ? tp.releases : [];
  return { settings, tp, releases, env_maintenance: envMaintOn };
}

async function saveSystemRow(supabase, settingsPatch, tpPatch) {
  const cur = await getSystemRow(supabase);
  const nextSettings = {
    ...DEFAULT_SYSTEM_SETTINGS,
    ...cur.settings,
    ...(settingsPatch || {}),
    hideFromSearch: true
  };
  const nextTp = {
    ...cur.tp,
    ...(tpPatch || {})
  };
  await supabase.from('koda_users').upsert({
    tg_id: SYSTEM_ROW_ID,
    display_name: '__KODA_SYSTEM__',
    username: '',
    settings: nextSettings,
    taste_profile: nextTp,
    updated_at: new Date().toISOString()
  }, { onConflict: 'tg_id' });
  return { settings: nextSettings, tp: nextTp };
}

async function ensureAudioBucket(supabase) {
  const bucket = getAudioBucket();
  try {
    await supabase.storage.createBucket(bucket, { public: true });
  } catch {}
  return bucket;
}

function isNowPlayingHidden(settings) {
  return Boolean(settings && (settings.hideNowPlaying || settings.privateSession));
}

function normalizeNowPlaying(tp, settings) {
  if (isNowPlayingHidden(settings)) return null;
  const np = tp && tp.now_playing ? tp.now_playing : null;
  if (!np || !np.title) return null;
  const updatedMs = Number(np.updated_at || 0);
  const ageMs = Date.now() - updatedMs;
  const isLive = Boolean(np.is_playing) && ageMs >= 0 && ageMs < 10 * 60 * 1000;
  return {
    title: np.title || '',
    artist: np.artist || '',
    cover: np.cover || '',
    track_key: np.track_key || '',
    duration: np.duration || 0,
    updated_at: updatedMs,
    is_live: isLive
  };
}

function formatFriendCard(u) {
  const tp = u.taste_profile || {};
  const st = u.settings || {};
  const favArts = st.hideFavArtists ? [] : (Array.isArray(tp.favorite_artists) ? tp.favorite_artists : []);
  const av = tp.artist_verification || null;
  return {
    tg_id: Number(u.tg_id),
    display_name: u.display_name || u.username || ('User ' + u.tg_id),
    username: u.username || '',
    bio: u.bio || '',
    avatar_url: u.avatar_url || '',
    banner_theme: u.banner_theme || 'obsidian',
    now_playing: normalizeNowPlaying(tp, st),
    favorite_artists: favArts.slice(0, 4),
    is_verified_artist: Boolean(av && av.status === 'approved'),
    updated_at: u.updated_at
  };
}

function formatPublicRelease(r) {
  return {
    id: r.id,
    tg_id: Number(r.tg_id || 0),
    title: r.title || 'Без названия',
    artist: r.feat ? `${r.artist}, ${r.feat}` : (r.artist || 'Артист KODA'),
    primary_artist: r.artist || 'Артист KODA',
    feat: r.feat || '',
    genre: r.genre || 'KODA Release',
    duration: Number(r.duration || 180),
    cover: r.cover_url || '',
    audio_url: r.audio_url || '',
    status: r.status || 'pending',
    reject_reason: r.reject_reason || '',
    created_at: r.created_at || 0
  };
}

async function attachAuthorsToPlaylists(supabase, playlists, filterHiddenAuthors = false) {
  if (!Array.isArray(playlists) || !playlists.length) return [];
  const tgIds = [...new Set(playlists.map(p => p.tg_id).filter(id => Number(id) > 0))];
  let usersMap = {};
  if (tgIds.length) {
    const { data: users } = await supabase
      .from('koda_users')
      .select('*')
      .in('tg_id', tgIds);
    for (const u of users || []) {
      usersMap[String(u.tg_id)] = u;
    }
  }
  return playlists
    .filter(p => {
      if (!filterHiddenAuthors) return true;
      const u = usersMap[String(p.tg_id)];
      return !(u && u.settings && u.settings.hidePlaylists);
    })
    .map(p => {
      const u = usersMap[String(p.tg_id)] || {};
      return {
        id: p.id,
        tg_id: Number(p.tg_id),
        title: p.title,
        source: p.source || 'KODA',
        cover_url: p.cover_url || '',
        tracks: Array.isArray(p.tracks) ? p.tracks : [],
        is_public: p.is_public !== false,
        updated_at: p.updated_at,
        author_tg_id: Number(p.tg_id),
        author_name: u.display_name || u.username || 'Пользователь KODA',
        author_handle: u.username || '',
        author_avatar: u.avatar_url || ''
      };
    });
}

async function fetchCommunityPlaylists(supabase, excludeTgId, searchQuery) {
  let q = supabase
    .from('koda_playlists')
    .select('*')
    .limit(80);

  if (excludeTgId) {
    q = q.neq('tg_id', excludeTgId);
  }
  if (searchQuery && searchQuery.trim()) {
    q = q.ilike('title', `%${searchQuery.trim()}%`);
  }

  const { data } = await q;
  const nonEmpty = (data || [])
    .filter(p => Number(p.tg_id) > 0 && p.is_public !== false && Array.isArray(p.tracks) && p.tracks.length > 0)
    .sort((a, b) => (Date.parse(b.updated_at || '') || 0) - (Date.parse(a.updated_at || '') || 0));
  const enriched = await attachAuthorsToPlaylists(supabase, nonEmpty, true);
  return enriched.slice(0, 24);
}

async function fetchFriendsByIds(supabase, friendIds) {
  const cleanIds = [...new Set((friendIds || []).map(Number).filter(n => Number.isFinite(n) && n > 0))];
  if (!cleanIds.length) return [];
  const { data: rows } = await supabase
    .from('koda_users')
    .select('*')
    .in('tg_id', cleanIds);
  const byId = Object.fromEntries((rows || []).map(u => [String(u.tg_id), formatFriendCard(u)]));
  return cleanIds.map(id => byId[String(id)]).filter(Boolean);
}

function calcTasteMatch(myLikes, myArtists, targetLikes, targetArtists) {
  const mySet = new Set();
  const targetSet = new Set();
  for (const a of myArtists || []) {
    const n = typeof a === 'string' ? a : a?.name;
    if (n) mySet.add(n.trim().toLowerCase());
  }
  for (const t of myLikes || []) {
    const a = String(t?.artist || '').split(',')[0].trim().toLowerCase();
    if (a) mySet.add(a);
  }
  for (const a of targetArtists || []) {
    const n = typeof a === 'string' ? a : a?.name;
    if (n) targetSet.add(n.trim().toLowerCase());
  }
  for (const t of targetLikes || []) {
    const a = String(t?.artist || '').split(',')[0].trim().toLowerCase();
    if (a) targetSet.add(a);
  }
  if (!mySet.size || !targetSet.size) return null;
  let shared = 0;
  for (const x of mySet) {
    if (targetSet.has(x)) shared++;
  }
  const union = new Set([...mySet, ...targetSet]).size;
  const raw = Math.round((shared / Math.max(1, Math.min(mySet.size, targetSet.size))) * 100);
  const blended = Math.round((raw * 0.7) + ((shared / Math.max(1, union)) * 100 * 0.3));
  return Math.max(12, Math.min(99, blended || 15));
}

async function safeUpsertLike(supabase, tgId, trackKey, trackData) {
  const row = {
    tg_id: tgId,
    track_key: trackKey,
    track_data: trackData,
    created_at: new Date().toISOString()
  };
  const { error } = await supabase
    .from('koda_likes')
    .upsert(row, { onConflict: 'tg_id,track_key' });
  if (error) {
    await supabase.from('koda_likes').delete().eq('tg_id', tgId).eq('track_key', trackKey);
    const { error: insErr } = await supabase.from('koda_likes').insert(row);
    if (insErr) {
      await supabase.from('koda_likes').insert({ tg_id: tgId, track_key: trackKey, track_data: trackData });
    }
  }
}

async function fetchAllLikesForUser(supabase, tgId, maxRows = 2000) {
  const all = [];
  const pageSize = 1000;
  for (let offset = 0; offset < maxRows; offset += pageSize) {
    const end = Math.min(offset + pageSize - 1, maxRows - 1);
    const { data, error } = await supabase
      .from('koda_likes')
      .select('*')
      .eq('tg_id', tgId)
      .range(offset, end);
    if (error || !Array.isArray(data) || !data.length) break;
    all.push(...data);
    if (data.length < pageSize) break;
  }
  return all;
}

async function bulkUpsertLikes(supabase, tgId, tracks) {
  if (!Array.isArray(tracks) || !tracks.length) return 0;
  const nowBase = Date.now();
  const seen = new Set();
  const rows = [];
  for (let i = 0; i < tracks.length && rows.length < 2000; i++) {
    const t = tracks[i];
    if (!t || !t.title) continue;
    const key = String(t.track_key || ((t.artist || '') + '__' + (t.title || '')).toLowerCase().replace(/[^a-zа-яё0-9_]/gi, '')).slice(0, 180);
    if (!key || seen.has(key)) continue;
    seen.add(key);
    const compact = compactTrackForMirror(t);
    if (!compact) continue;
    rows.push({
      tg_id: tgId,
      track_key: key,
      track_data: compact,
      created_at: new Date(nowBase - i).toISOString()
    });
  }
  if (!rows.length) return 0;
  for (let i = 0; i < rows.length; i += 200) {
    const chunk = rows.slice(i, i + 200);
    const { error } = await supabase
      .from('koda_likes')
      .upsert(chunk, { onConflict: 'tg_id,track_key' });
    if (error) {
      const keys = chunk.map(r => r.track_key);
      await supabase.from('koda_likes').delete().eq('tg_id', tgId).in('track_key', keys);
      const { error: insErr } = await supabase.from('koda_likes').insert(chunk);
      if (insErr) {
        const bare = chunk.map(r => ({ tg_id: r.tg_id, track_key: r.track_key, track_data: r.track_data }));
        await supabase.from('koda_likes').insert(bare);
      }
    }
  }
  return rows.length;
}

async function safeUpsertPlaylist(supabase, tgId, pl) {
  const plId = String(pl?.id || `pl_${tgId}_${Date.now()}`).slice(0, 120);
  // SECURITY (IDOR fix): verify existing playlist belongs to current tgId before updating!
  const { data: existingPl } = await supabase
    .from('koda_playlists')
    .select('tg_id')
    .eq('id', plId)
    .maybeSingle();
  if (existingPl && Number(existingPl.tg_id) !== Number(tgId)) {
    const err = new Error('FORBIDDEN_PLAYLIST_OWNER');
    err.statusCode = 403;
    throw err;
  }

  const cleanTracks = Array.isArray(pl?.tracks)
    ? pl.tracks.map(compactTrackForMirror).filter(Boolean).slice(0, 2000)
    : [];
  const row = {
    id: plId,
    tg_id: tgId,
    title: String(pl?.title || 'Плейлист').slice(0, 120),
    source: String(pl?.source || 'KODA').slice(0, 40),
    cover_url: sanitizeSafeUrl(pl?.cover_url || pl?.cover || ''),
    tracks: cleanTracks,
    is_public: pl?.is_public !== false,
    updated_at: new Date().toISOString()
  };
  const { error } = await supabase
    .from('koda_playlists')
    .upsert(row, { onConflict: 'id' });
  if (error) {
    await supabase.from('koda_playlists').delete().eq('id', plId).eq('tg_id', tgId);
    await supabase.from('koda_playlists').insert(row);
  }
  return plId;
}

function compactTrackForMirror(t) {
  if (!t || !t.title) return null;
  return {
    id: String(t.id || '').slice(0, 120),
    title: String(t.title || '').slice(0, 140),
    artist: String(t.artist || '').slice(0, 140),
    artists: Array.isArray(t.artists) ? t.artists.slice(0, 6) : undefined,
    cover: String(t.cover || '').slice(0, 500),
    duration: Number(t.duration || 0),
    genre: String(t.genre || '').slice(0, 40),
    provider: t.provider ? String(t.provider).slice(0, 32) : undefined,
    ymId: t.ymId ? String(t.ymId).slice(0, 64) : undefined,
    scId: t.scId ? String(t.scId).slice(0, 64) : undefined,
    dzId: t.dzId ? String(t.dzId).slice(0, 64) : undefined,
    ytId: t.ytId ? String(t.ytId).slice(0, 64) : undefined,
    directAudioUrl: t.directAudioUrl ? sanitizeSafeUrl(t.directAudioUrl, 600) || undefined : undefined
  };
}

function compactPlaylistForMirror(p) {
  if (!p || !p.id) return null;
  const tracks = Array.isArray(p.tracks) ? p.tracks.map(compactTrackForMirror).filter(Boolean).slice(0, 60) : [];
  return {
    id: String(p.id),
    title: String(p.title || 'Плейлист').slice(0, 120),
    source: String(p.source || 'KODA').slice(0, 40),
    cover_url: String(p.cover_url || p.cover || (tracks[0] ? tracks[0].cover : '') || '').slice(0, 500),
    tracks,
    is_public: p.is_public !== false,
    updated_at: p.updated_at || new Date().toISOString()
  };
}

export default async function handler(req, res) {
  res.setHeader('Cache-Control', 'no-store, no-cache, must-revalidate, proxy-revalidate');
  res.setHeader('Pragma', 'no-cache');
  res.setHeader('Expires', '0');
  res.setHeader('X-Content-Type-Options', 'nosniff');
  res.setHeader('X-Frame-Options', 'DENY');
  res.setHeader('Referrer-Policy', 'no-referrer');
  if (req.method === 'OPTIONS') return res.status(200).end();

  const supabase = getSupabase();
  if (!supabase) {
    return res.status(503).json({ error: 'Supabase not configured' });
  }

  const initData = String(req.headers['x-telegram-init-data'] || '');
  const kodaSessionHdr = String(req.headers['x-koda-session'] || '').trim();
  const authRes = kodaSessionHdr
    ? verifyAppSessionToken(kodaSessionHdr)
    : (initData.startsWith('koda_sess:')
        ? verifyAppSessionToken(initData)
        : verifyTelegramInitData(initData, process.env.TELEGRAM_BOT_TOKEN || process.env.BOT_TOKEN));
  const tgUser = authRes.user;
  const authReason = authRes.reason;
  const tgId = tgUser?.id ? Number(tgUser.id) : null;
  const adminCfg = getAdminConfig();
  const isAdmin = isAdminUser(tgUser);

  try {
    // 0. Public System Status & Approved KODA Releases (works for everyone, checks maintenance)
    if (req.method === 'GET' && req.query && req.query.system_status) {
      if (tgId && tgUser) {
        const tgFullName = [tgUser.first_name, tgUser.last_name].filter(Boolean).join(' ').trim() || tgUser.username || 'User';
        const tgHandle = tgUser.username ? `@${tgUser.username}` : '';
        const { error: regErr } = await supabase.from('koda_users').upsert({
          tg_id: tgId,
          username: tgHandle,
          display_name: tgFullName,
          avatar_url: tgUser.photo_url || '',
          updated_at: new Date().toISOString()
        }, { onConflict: 'tg_id', ignoreDuplicates: true });
        if (regErr) {
          await supabase.from('koda_users').upsert({
            tg_id: tgId,
            username: tgHandle,
            display_name: tgFullName
          }, { onConflict: 'tg_id', ignoreDuplicates: true });
        }
      }
      const sys = await getSystemRow(supabase);
      const approvedReleases = sys.releases
        .filter(r => r && r.status === 'approved' && r.audio_url)
        .map(formatPublicRelease)
        .slice(0, 60);

      return res.status(200).json({
        maintenance: Boolean(sys.settings.maintenance),
        title: sys.settings.maintenance_title || DEFAULT_SYSTEM_SETTINGS.maintenance_title,
        message: sys.settings.maintenance_message || DEFAULT_SYSTEM_SETTINGS.maintenance_message,
        eta: sys.settings.maintenance_eta || '',
        is_admin: isAdmin,
        tg_id: tgId,
        auth_reason: authReason,
        has_admin_env: adminCfg.configured,
        approved_releases: approvedReleases
      });
    }

    // 0. iOS Widget Cloud Sync (works on ESign / sideloaded IPAs even without App Groups!)
    if (req.method === 'GET' && req.query && req.query.ios_widget) {
      const devKey = String(req.query.ios_widget || '').trim().toLowerCase().replace(/[^a-f0-9_-]/g, '').slice(0, 64);
      if (devKey.length < 8) return res.status(400).json({ ok: false, error: 'Invalid device key' });
      const sys = await getSystemRow(supabase);
      const store = (sys.tp && typeof sys.tp.widget_states === 'object' && sys.tp.widget_states) ? sys.tp.widget_states : {};
      const entry = store[devKey] || null;
      return res.status(200).json({ ok: true, state: entry });
    }

    // 0B. Rich Share Landing HTML Page (`GET /api/library?open=profile|track|playlist|likes`)
    if (req.method === 'GET' && req.query && req.query.open) {
      const kind = String(req.query.open || '').trim().toLowerCase();
      res.setHeader('Content-Type', 'text/html; charset=utf-8');
      res.setHeader('X-Frame-Options', 'SAMEORIGIN');

      if (kind === 'profile') {
        const targetId = Number(req.query.id || 0);
        if (Number.isFinite(targetId) && targetId > 0) {
          const [uRes, likesRows] = await Promise.all([
            supabase.from('koda_users').select('display_name, username, bio, avatar_url, taste_profile').eq('tg_id', targetId).maybeSingle(),
            fetchAllLikesForUser(supabase, targetId, 300)
          ]);
          const u = uRes.data;
          const name = u?.display_name || 'Слушатель KODA';
          const handle = u?.username || '';
          const bio = u?.bio || '';
          const likesCount = (likesRows || []).length || (Array.isArray(u?.taste_profile?.likes_mirror) ? u.taste_profile.likes_mirror.length : 0);
          const avatar = (u?.avatar_url && String(u.avatar_url).startsWith('http')) ? u.avatar_url : '';
          const favs = Array.isArray(u?.taste_profile?.favorite_artists)
            ? u.taste_profile.favorite_artists.map(a => (typeof a === 'string' ? a : a?.name || '')).filter(Boolean).slice(0, 4)
            : [];
          return res.status(200).send(renderKodaShareHtml({
            kindLabel: 'ПРОФИЛЬ KODA',
            title: name,
            subtitle: [handle, bio].filter(Boolean).join(' · ') || 'Профиль в KODA Music',
            meta: `${likesCount} любимых${favs.length ? ' · ' + favs.join(', ') : ''}`,
            imageUrl: avatar,
            deepLink: `koda://profile?id=${targetId}`
          }));
        }
      }

      if (kind === 'track') {
        const title = String(req.query.title || 'Трек').trim().slice(0, 140);
        const artist = String(req.query.artist || 'KODA Music').trim().slice(0, 140);
        const cover = sanitizeSafeUrl(req.query.cover || '', 500);
        const sec = Math.max(0, Math.min(86400, Number(req.query.sec || 0)));
        const secFmt = sec > 0 ? `${Math.floor(sec / 60)}:${String(sec % 60).padStart(2, '0')}` : '';
        const qParts = [
          `title=${encodeURIComponent(title)}`,
          `artist=${encodeURIComponent(artist)}`,
          cover ? `cover=${encodeURIComponent(cover)}` : '',
          sec > 0 ? `sec=${sec}` : ''
        ].filter(Boolean).join('&');
        return res.status(200).send(renderKodaShareHtml({
          kindLabel: sec > 0 ? 'МОМЕНТ ТРЕКА' : 'ТРЕК',
          title,
          subtitle: artist,
          meta: sec > 0 ? `Старт с момента ${secFmt}` : 'Слушай без ограничений в KODA Music',
          imageUrl: cover,
          deepLink: `koda://track?${qParts}`
        }));
      }

      if (kind === 'playlist') {
        const plId = String(req.query.id || '').trim();
        const { data: plRow } = plId ? await supabase.from('koda_playlists').select('*').eq('id', plId).maybeSingle() : { data: null };
        const isHidden = Boolean(plRow && plRow.is_public === false);
        const tracks = (!isHidden && Array.isArray(plRow?.tracks)) ? plRow.tracks : [];
        const cover = isHidden ? '' : (plRow?.cover_url || (tracks[0]?.cover || ''));
        const rowsHtml = tracks.length
          ? `<div class="tracks">${tracks.slice(0, 5).map((t, i) => `<div class="tr"><div class="tr-num">0${i + 1}</div><div class="tr-info"><div class="tr-t">${escapeHtml(t?.title || '')}</div><div class="tr-a">${escapeHtml(t?.artist || '')}</div></div></div>`).join('')}</div>`
          : '';
        return res.status(200).send(renderKodaShareHtml({
          kindLabel: 'ПЛЕЙЛИСТ',
          title: isHidden ? 'Приватный плейлист' : (plRow?.title || 'Плейлист KODA'),
          subtitle: isHidden ? 'Этот плейлист скрыт автором' : 'Подборка треков в KODA Music',
          meta: isHidden ? '' : `${tracks.length} треков`,
          imageUrl: cover,
          deepLink: `koda://playlist?id=${encodeURIComponent(plId)}`,
          tracksHtml: rowsHtml
        }));
      }

      if (kind === 'likes') {
        const targetId = Number(req.query.id || 0);
        const [uRes, likesRows] = targetId > 0
          ? await Promise.all([
              supabase.from('koda_users').select('display_name, username, avatar_url, settings, taste_profile').eq('tg_id', targetId).maybeSingle(),
              fetchAllLikesForUser(supabase, targetId, 300)
            ])
          : [{ data: null }, []];
        const u = uRes.data;
        const hidden = Boolean(u?.settings?.hideLikes);
        const rawTracks = (likesRows || []).map(r => r.track_data).filter(Boolean);
        const tracks = hidden ? [] : (rawTracks.length ? rawTracks : (Array.isArray(u?.taste_profile?.likes_mirror) ? u.taste_profile.likes_mirror : []));
        const cover = tracks[0]?.cover || (u?.avatar_url && String(u.avatar_url).startsWith('http') ? u.avatar_url : '');
        const rowsHtml = tracks.length
          ? `<div class="tracks">${tracks.slice(0, 5).map((t, i) => `<div class="tr"><div class="tr-num">0${i + 1}</div><div class="tr-info"><div class="tr-t">${escapeHtml(t?.title || '')}</div><div class="tr-a">${escapeHtml(t?.artist || '')}</div></div></div>`).join('')}</div>`
          : '';
        return res.status(200).send(renderKodaShareHtml({
          kindLabel: 'ЛЮБИМЫЕ ТРЕКИ',
          title: `Любимые · ${u?.display_name || 'KODA'}`,
          subtitle: hidden ? 'Коллекция скрыта настройками приватности' : 'Коллекция «Мне нравится» в KODA Music',
          meta: hidden ? '' : `${tracks.length} треков`,
          imageUrl: cover,
          deepLink: `koda://likes?id=${targetId}`,
          tracksHtml: rowsHtml
        }));
      }

      return res.status(404).send(renderKodaShareHtml({
        kindLabel: 'KODA MUSIC',
        title: 'Ссылка не найдена',
        subtitle: 'Откройте приложение KODA Music напрямую',
        meta: '',
        imageUrl: '',
        deepLink: 'koda://wave'
      }));
    }

    // 0C. Community Feed: real active PUBLIC Jam rooms + official KODA News + persisted General Chat
    if (req.method === 'GET' && req.query && req.query.community_feed) {
      const sys = await getSystemRow(supabase);
      const now = Date.now();
      const allRooms = pruneJamRooms(sys.tp?.jam_rooms, now);
      const publicJams = Object.values(allRooms)
        .filter(r => r && r.is_public === true && (now - Number(r.updated_at || 0)) < 25 * 60 * 1000 && r.track)
        .map(normalizeJamRoom)
        .filter(Boolean)
        .sort((a, b) => Number(b.updated_at || 0) - Number(a.updated_at || 0))
        .slice(0, 20);
      const news = (Array.isArray(sys.tp?.koda_news) ? sys.tp.koda_news : []).slice(0, 40);
      const generalChat = (Array.isArray(sys.tp?.community_chat) ? sys.tp.community_chat : []).slice(-80);
      return res.status(200).json({
        ok: true,
        public_jams: publicJams,
        news,
        general_chat: generalChat
      });
    }

    // 1. Public community playlists discovery (excludes users with hidePlaylists)
    if (req.method === 'GET' && req.query && req.query.community) {
      const searchQ = String(req.query.q || '');
      const community = await fetchCommunityPlaylists(supabase, tgId, searchQ);
      return res.status(200).json({ community_playlists: community });
    }

    // 2. Open a directly shared playlist (?shared_playlist=<id>)
    if (req.method === 'GET' && req.query && req.query.shared_playlist) {
      const plId = String(req.query.shared_playlist || '').trim();
      if (!plId) return res.status(400).json({ error: 'Missing playlist id' });
      const { data: plRow } = await supabase
        .from('koda_playlists')
        .select('*')
        .eq('id', plId)
        .maybeSingle();
      if (!plRow) {
        return res.status(404).json({ error: 'Плейлист не найден или был удалён' });
      }
      const isOwner = tgId && Number(plRow.tg_id) === Number(tgId);
      if (plRow.is_public === false && !isOwner) {
        return res.status(403).json({ error: 'Этот плейлист скрыт автором' });
      }
      const [enriched] = await attachAuthorsToPlaylists(supabase, [plRow], false);
      return res.status(200).json({ playlist: enriched });
    }

    // 3. Open a directly shared "Мне нравится" collection (?shared_likes=<tg_id>)
    if (req.method === 'GET' && req.query && req.query.shared_likes) {
      const targetId = Number(req.query.shared_likes);
      if (!Number.isFinite(targetId) || targetId <= 0) {
        return res.status(400).json({ error: 'Invalid user ID' });
      }
      const [userRes, likesRows] = await Promise.all([
        supabase.from('koda_users').select('*').eq('tg_id', targetId).maybeSingle(),
        fetchAllLikesForUser(supabase, targetId, 2000)
      ]);
      const likesRes = { data: likesRows };
      if (!userRes.data) {
        return res.status(404).json({ error: 'Пользователь не найден' });
      }
      const u = userRes.data;
      const isSelf = tgId && Number(tgId) === targetId;
      if (!isSelf && u.settings && u.settings.hideLikes) {
        return res.status(403).json({ error: 'Пользователь скрыл коллекцию «Мне нравится» в настройках конфиденциальности' });
      }
      const rawTracks = (likesRes.data || [])
        .slice()
        .sort((a, b) => (Date.parse(b.created_at || '') || 0) - (Date.parse(a.created_at || '') || 0))
        .map(r => r.track_data)
        .filter(Boolean);
      const tracks = rawTracks.length ? rawTracks : (Array.isArray(u.taste_profile?.likes_mirror) ? u.taste_profile.likes_mirror : []);
      return res.status(200).json({
        shared_likes: {
          tg_id: targetId,
          author_tg_id: targetId,
          author_name: u.display_name || u.username || 'Пользователь KODA',
          author_handle: u.username || '',
          author_avatar: u.avatar_url || '',
          tracks
        }
      });
    }

    // 4. Search KODA users to add as friends (excludes system row tg_id=0, never fails on column names)
    if (req.method === 'GET' && req.query && req.query.friends_search) {
      const rawQ = String(req.query.q || '').trim();
      const cleaned = rawQ
        .replace(/^https?:\/\/(?:t\.me|telegram\.me)\//i, '')
        .replace(/^@+/, '')
        .trim();
      const lowQ = cleaned.toLowerCase();
      if (lowQ.length < 2) {
        return res.status(200).json({ users: [], total_other_users: 0, matched_self: false });
      }

      const { data: allRows, error: searchErr } = await supabase
        .from('koda_users')
        .select('*')
        .gt('tg_id', 0)
        .limit(500);

      if (searchErr) {
        console.error('[koda_library] friends_search error:', searchErr.message);
        return res.status(500).json({ error: 'Ошибка поиска пользователей', users: [] });
      }

      const sortedRows = (allRows || []).slice().sort((a, b) => {
        const ta = a.updated_at ? Date.parse(a.updated_at) || 0 : 0;
        const tb = b.updated_at ? Date.parse(b.updated_at) || 0 : 0;
        return tb - ta;
      });

      let matchedSelf = false;
      let pool = sortedRows.filter(u => {
        if (Number(u.tg_id) <= 0) return false;
        if (tgId && Number(u.tg_id) === tgId) {
          if (lowQ) {
            const myUn = String(u.username || '').replace(/^@+/, '').toLowerCase();
            const myDn = String(u.display_name || '').toLowerCase();
            if (myUn.includes(lowQ) || myDn.includes(lowQ) || String(u.tg_id) === lowQ) {
              matchedSelf = true;
            }
          }
          return false;
        }
        if (u.settings && u.settings.hideFromSearch) return false;
        return true;
      });

      const totalOtherUsers = pool.length;

      if (/^\d{5,}$/.test(cleaned) && !pool.some(u => String(u.tg_id) === cleaned)) {
        const { data: exactIdRow } = await supabase
          .from('koda_users')
          .select('*')
          .eq('tg_id', Number(cleaned))
          .maybeSingle();
        if (exactIdRow && Number(exactIdRow.tg_id) > 0 && (!tgId || Number(exactIdRow.tg_id) !== tgId) && !(exactIdRow.settings && exactIdRow.settings.hideFromSearch)) {
          pool.unshift(exactIdRow);
        }
      }

      if (lowQ) {
        const scored = [];
        for (const u of pool) {
          const unameRaw = String(u.username || '').trim().toLowerCase();
          const unameNoAt = unameRaw.replace(/^@+/, '');
          const dname = String(u.display_name || '').trim().toLowerCase();
          const idStr = String(u.tg_id || '');
          const bioLow = String(u.bio || '').trim().toLowerCase();

          let score = 0;
          if (unameNoAt === lowQ || idStr === lowQ) score = 100;
          else if (dname === lowQ) score = 95;
          else if (unameNoAt.startsWith(lowQ)) score = 80;
          else if (dname.startsWith(lowQ)) score = 75;
          else if (unameNoAt.includes(lowQ)) score = 60;
          else if (dname.includes(lowQ)) score = 55;
          else if (idStr.includes(lowQ)) score = 50;
          else if (bioLow.includes(lowQ)) score = 30;

          if (score > 0) scored.push({ score, u });
        }
        scored.sort((a, b) => b.score - a.score);
        pool = scored.map(x => x.u);
      }

      const list = pool.slice(0, 30).map(formatFriendCard);
      return res.status(200).json({
        users: list,
        total_other_users: totalOtherUsers,
        matched_self: matchedSelf
      });
    }

    // 5. View another user's KODA profile (live synced with mirror fallback)
    if (req.method === 'GET' && req.query && req.query.friend_profile) {
      const targetId = Number(req.query.friend_profile);
      if (!Number.isFinite(targetId) || targetId <= 0) {
        return res.status(400).json({ error: 'Invalid user ID' });
      }

      const [targetUserRes, targetLikesRows, targetPlRes, myUserRes, myLikesRes] = await Promise.all([
        supabase.from('koda_users').select('*').eq('tg_id', targetId).maybeSingle(),
        fetchAllLikesForUser(supabase, targetId, 2000),
        supabase.from('koda_playlists').select('*').eq('tg_id', targetId).limit(40),
        tgId ? supabase.from('koda_users').select('taste_profile').eq('tg_id', tgId).maybeSingle() : Promise.resolve({ data: null }),
        tgId ? supabase.from('koda_likes').select('*').eq('tg_id', tgId).limit(120) : Promise.resolve({ data: [] })
      ]);
      const targetLikesRes = { data: targetLikesRows };

      if (!targetUserRes.data) {
        return res.status(404).json({ error: 'Пользователь не найден' });
      }

      const u = targetUserRes.data;
      const tp = u.taste_profile || {};
      const st = u.settings || {};

      const hideLikes = Boolean(st.hideLikes);
      const hidePlaylists = Boolean(st.hidePlaylists);
      const hideFavArtists = Boolean(st.hideFavArtists);
      const hideNowPlaying = isNowPlayingHidden(st);

      const rawTargetLikes = (targetLikesRes.data || [])
        .slice()
        .sort((a, b) => (Date.parse(b.created_at || '') || 0) - (Date.parse(a.created_at || '') || 0))
        .map(r => r.track_data)
        .filter(Boolean);
      const mirrorLikes = Array.isArray(tp.likes_mirror) ? tp.likes_mirror.filter(Boolean) : [];
      const effectiveTargetLikes = rawTargetLikes.length ? rawTargetLikes : mirrorLikes;
      const targetLikes = hideLikes ? [] : effectiveTargetLikes;

      const targetFavArtists = hideFavArtists ? [] : (Array.isArray(tp.favorite_artists) ? tp.favorite_artists : []);
      const myTp = myUserRes.data?.taste_profile || {};
      const myFriendIds = Array.isArray(myTp.friend_ids) ? myTp.friend_ids.map(Number) : [];
      const rawMyLikes = (myLikesRes.data || []).map(r => r.track_data).filter(Boolean);
      const myLikes = rawMyLikes.length ? rawMyLikes : (Array.isArray(myTp.likes_mirror) ? myTp.likes_mirror : []);
      const myFavArtists = Array.isArray(myTp.favorite_artists) ? myTp.favorite_artists : [];
      const av = tp.artist_verification || null;

      const rawTargetPls = (targetPlRes.data || [])
        .filter(p => p && p.is_public !== false)
        .sort((a, b) => (Date.parse(b.updated_at || '') || 0) - (Date.parse(a.updated_at || '') || 0));
      const mirrorPls = Array.isArray(tp.playlists_mirror)
        ? tp.playlists_mirror.filter(p => p && p.is_public !== false)
        : [];
      const effectivePls = rawTargetPls.length ? rawTargetPls : mirrorPls;

      const playlists = hidePlaylists ? [] : effectivePls.map(p => ({
        id: p.id,
        title: p.title,
        source: p.source || 'KODA',
        cover_url: p.cover_url || (Array.isArray(p.tracks) && p.tracks[0] ? p.tracks[0].cover : '') || '',
        tracks: Array.isArray(p.tracks) ? p.tracks : [],
        is_public: true,
        author_tg_id: targetId,
        author_name: u.display_name || u.username || 'Пользователь KODA',
        author_handle: u.username || ''
      }));

      return res.status(200).json({
        profile: {
          tg_id: targetId,
          display_name: u.display_name || u.username || 'Пользователь KODA',
          username: u.username || '',
          bio: u.bio || '',
          avatar_url: u.avatar_url || '',
          banner_theme: u.banner_theme || 'obsidian',
          banner_url: u.banner_url || '',
          now_playing: normalizeNowPlaying(tp, st),
          is_verified_artist: Boolean(av && av.status === 'approved'),
          artist_stage_name: (av && av.status === 'approved') ? (av.stage_name || '') : '',
          pinned_quote: (tp.profile_custom && tp.profile_custom.pinned_quote) ? tp.profile_custom.pinned_quote : null,
          friends_count: Array.isArray(tp.friend_ids) ? tp.friend_ids.length : 0
        },
        privacy: {
          hide_now_playing: hideNowPlaying,
          hide_playlists: hidePlaylists,
          hide_likes: hideLikes,
          hide_fav_artists: hideFavArtists
        },
        likes_count: targetLikes.length,
        recent_likes: targetLikes.slice(0, 15),
        favorite_artists: targetFavArtists,
        playlists,
        is_friend: myFriendIds.includes(targetId),
        request_sent: Array.isArray(myTp.outgoing_friend_requests) && myTp.outgoing_friend_requests.map(Number).includes(targetId),
        request_received: Array.isArray(myTp.incoming_friend_requests) && myTp.incoming_friend_requests.some(r => Number(r?.tg_id || r) === targetId),
        taste_match: (hideLikes && hideFavArtists) ? null : calcTasteMatch(myLikes, myFavArtists, targetLikes, targetFavArtists)
      });
    }

    // 5A. Standalone App Login Code Issue (Bot -> API) & Exchange (App -> API)
    if (req.method === 'POST') {
      const preBody = req.body || {};
      if (preBody.action === 'issue_login_code') {
        const expectedInt = getBotInternalSecret();
        const gotInt = String(req.headers['x-bot-internal-secret'] || '').trim();
        if (!timingSafeEqualStr(gotInt, expectedInt)) {
          return res.status(403).json({ ok: false, error: 'Forbidden' });
        }
        const u = preBody.payload?.user || {};
        const uid = Number(u.id || 0);
        if (!Number.isFinite(uid) || uid <= 0) {
          return res.status(400).json({ ok: false, error: 'Invalid user' });
        }
        const sys = await getSystemRow(supabase);
        const now = Date.now();
        const prevCodes = (sys.tp && typeof sys.tp.login_codes === 'object' && sys.tp.login_codes) ? sys.tp.login_codes : {};
        const cleanCodes = {};
        for (const [k, v] of Object.entries(prevCodes)) {
          if (v && Number(v.exp || 0) > now) cleanCodes[k] = v;
        }
        let code = '';
        for (let tries = 0; tries < 10; tries++) {
          const cand = String(crypto.randomInt(100000, 1000000));
          if (!cleanCodes[cand]) { code = cand; break; }
        }
        cleanCodes[code] = {
          user: {
            id: uid,
            first_name: String(u.first_name || '').slice(0, 64),
            last_name: String(u.last_name || '').slice(0, 64),
            username: String(u.username || '').replace(/^@+/, '').slice(0, 64),
            photo_url: String(u.photo_url || '').slice(0, 400)
          },
          exp: now + 10 * 60 * 1000
        };
        await saveSystemRow(supabase, null, { login_codes: cleanCodes });
        return res.status(200).json({ ok: true, code, expires_in: 600 });
      }

      if (preBody.action === 'save_widget_state') {
        const p = preBody.payload || {};
        const devKey = String(p.device_key || '').trim().toLowerCase().replace(/[^a-f0-9_-]/g, '').slice(0, 64);
        const st = (p.state && typeof p.state === 'object') ? p.state : null;
        if (devKey.length < 8 || !st) {
          return res.status(400).json({ ok: false, error: 'Invalid widget payload' });
        }
        const safeUrl = (u) => {
          const s = String(u || '').trim();
          return (s.startsWith('https://') || s.startsWith('http://')) ? s.slice(0, 500) : '';
        };
        const recentRaw = Array.isArray(st.recent) ? st.recent.slice(0, 4) : [];
        const cleanState = {
          title: String(st.title || 'Моя волна').slice(0, 140),
          artist: String(st.artist || 'KODA Music').slice(0, 140),
          playing: Boolean(st.playing),
          coverUrl: safeUrl(st.coverUrl || st.cover),
          updatedAt: Date.now(),
          recent: recentRaw.map((item, idx) => ({
            title: String((item && item.title) || '').slice(0, 140),
            artist: String((item && item.artist) || '').slice(0, 140),
            coverFile: String((item && item.coverFile) || ('recent_' + idx + '.jpg')).slice(0, 64),
            coverUrl: safeUrl((item && (item.coverUrl || item.cover)) || '')
          }))
        };
        const sys = await getSystemRow(supabase);
        const prevMap = (sys.tp && typeof sys.tp.widget_states === 'object' && sys.tp.widget_states) ? { ...sys.tp.widget_states } : {};
        prevMap[devKey] = cleanState;
        const keys = Object.keys(prevMap);
        if (keys.length > 200) {
          keys.sort((a, b) => Number(prevMap[b]?.updatedAt || 0) - Number(prevMap[a]?.updatedAt || 0));
          for (const oldK of keys.slice(200)) delete prevMap[oldK];
        }
        await saveSystemRow(supabase, null, { widget_states: prevMap });
        return res.status(200).json({ ok: true });
      }

      if (preBody.action === 'media_search') {
        const hasClientHdr = String(req.headers['x-koda-client'] || '').trim() === 'koda-native-v5';
        if (!tgId && !hasClientHdr) {
          return res.status(403).json({ ok: false, error: 'Forbidden' });
        }
        const q = String(preBody.payload?.query || '').trim().slice(0, 80);
        const stickersOnly = preBody.payload?.stickers === true;
        const limit = Math.max(8, Math.min(30, Number(preBody.payload?.limit || 24)));
        const tenorKey = String(process.env.TENOR_API_KEY || 'LIVDSRZULELA').trim();
        const items = [];
        try {
          const base = q
            ? `https://g.tenor.com/v1/search?q=${encodeURIComponent(q)}&key=${encodeURIComponent(tenorKey)}&limit=${limit}&locale=ru_RU&media_filter=minimal${stickersOnly ? '&searchfilter=sticker' : ''}`
            : `https://g.tenor.com/v1/trending?key=${encodeURIComponent(tenorKey)}&limit=${limit}&locale=ru_RU&media_filter=minimal${stickersOnly ? '&searchfilter=sticker' : ''}`;
          const r = await fetch(base, { headers: { 'User-Agent': 'KODA-Music/6.6' } });
          if (r.ok) {
            const d = await r.json();
            const list = Array.isArray(d?.results) ? d.results : [];
            for (const it of list) {
              const media = Array.isArray(it?.media) && it.media[0] ? it.media[0] : {};
              const fullUrl =
                media.gif_transparent?.url ||
                media.tinygif_transparent?.url ||
                media.webp_transparent?.url ||
                media.mediumgif?.url ||
                media.gif?.url ||
                media.tinygif?.url ||
                '';
              const prevUrl =
                media.tinygif_transparent?.url ||
                media.nanogif_transparent?.url ||
                media.tinygif?.url ||
                media.nanogif?.url ||
                fullUrl;
              if (fullUrl) {
                items.push({
                  id: String(it.id || '').slice(0, 48),
                  title: String(it.content_description || it.title || '').slice(0, 64),
                  url: sanitizeSafeUrl(fullUrl, 600),
                  preview_url: sanitizeSafeUrl(prevUrl, 600) || sanitizeSafeUrl(fullUrl, 600),
                  is_sticker: stickersOnly
                });
              }
            }
          }
        } catch {}

        // Fallback 1: Giphy API if configured
        if (!items.length && process.env.GIPHY_API_KEY) {
          const giphyKey = String(process.env.GIPHY_API_KEY).trim();
          try {
            const kindPath = stickersOnly ? 'stickers' : 'gifs';
            const gUrl = q
              ? `https://api.giphy.com/v1/${kindPath}/search?api_key=${encodeURIComponent(giphyKey)}&q=${encodeURIComponent(q)}&limit=${limit}&lang=ru`
              : `https://api.giphy.com/v1/${kindPath}/trending?api_key=${encodeURIComponent(giphyKey)}&limit=${limit}`;
            const gr = await fetch(gUrl, { headers: { 'User-Agent': 'KODA-Music/6.7' } });
            if (gr.ok) {
              const gd = await gr.json();
              for (const it of (Array.isArray(gd?.data) ? gd.data : [])) {
                const imgs = it?.images || {};
                const fullUrl = imgs.fixed_height?.url || imgs.original?.url || '';
                const prevUrl = imgs.fixed_width_small?.url || imgs.fixed_height_small?.url || fullUrl;
                if (fullUrl) {
                  items.push({
                    id: String(it.id || '').slice(0, 48),
                    title: String(it.title || '').slice(0, 64),
                    url: sanitizeSafeUrl(fullUrl, 600),
                    preview_url: sanitizeSafeUrl(prevUrl, 600) || sanitizeSafeUrl(fullUrl, 600),
                    is_sticker: stickersOnly
                  });
                }
              }
            }
          } catch {}
        }

        // Fallback 2: Free keyless open GIF reaction APIs (nekos.best) so GIF tab NEVER fails empty!
        if (!items.length && !stickersOnly) {
          const lowQ = q.toLowerCase();
          const catMap = [
            { keys: ['привет', 'хай', 'hi', 'hello', 'wave'], cat: 'wave' },
            { keys: ['смех', 'хаха', 'лол', 'lol', 'laugh', 'угар'], cat: 'laugh' },
            { keys: ['танц', 'dance', 'вайб', 'музык', 'кач', 'vibe'], cat: 'dance' },
            { keys: ['обним', 'hug', 'любов', 'love', 'сердц'], cat: 'hug' },
            { keys: ['плач', 'груст', 'cry', 'sad'], cat: 'cry' },
            { keys: ['счаст', 'радост', 'happy', 'ура', 'кайф'], cat: 'happy' },
            { keys: ['подмиг', 'wink', 'улыб', 'smile'], cat: 'smile' },
            { keys: ['сплю', 'сон', 'sleep', 'ночь', 'спок'], cat: 'sleep' },
            { keys: ['шок', 'ого', 'wow', 'what', 'удив'], cat: 'blush' },
            { keys: ['злой', 'бесит', 'angry', 'mad'], cat: 'pout' },
            { keys: ['дай пять', 'highfive', 'бро', 'крут'], cat: 'highfive' },
            { keys: ['дума', 'хм', 'think'], cat: 'think' }
          ];
          let chosenCats = ['dance', 'laugh', 'happy', 'wave', 'highfive', 'smile'];
          if (lowQ) {
            const matched = catMap.filter(c => c.keys.some(k => lowQ.includes(k))).map(c => c.cat);
            if (matched.length) chosenCats = matched.slice(0, 2);
          }
          try {
            const perCat = Math.max(3, Math.ceil(limit / chosenCats.length));
            const fetched = await Promise.all(
              chosenCats.slice(0, 4).map(async cat => {
                try {
                  const nr = await fetch(`https://nekos.best/api/v2/${cat}?amount=${Math.min(10, perCat)}`, {
                    headers: { 'User-Agent': 'KODA-Music/6.7' }
                  });
                  if (!nr.ok) return [];
                  const nd = await nr.json();
                  return (Array.isArray(nd?.results) ? nd.results : []).map((r, idx) => ({
                    id: `nb_${cat}_${idx}_${Date.now()}`,
                    title: String(r?.anime_name || cat).slice(0, 64),
                    url: sanitizeSafeUrl(r?.url || '', 600),
                    preview_url: sanitizeSafeUrl(r?.url || '', 600),
                    is_sticker: false
                  })).filter(x => x.url);
                } catch {
                  return [];
                }
              })
            );
            for (const arr of fetched) items.push(...arr);
          } catch {}
        }

        return res.status(200).json({ ok: true, items: items.filter(x => x.url) });
      }

      if (preBody.action === 'transcribe_voice') {
        const hasClientHdr = String(req.headers['x-koda-client'] || '').trim() === 'koda-native-v5';
        if (!tgId && !hasClientHdr) {
          return res.status(403).json({ ok: false, error: 'Forbidden' });
        }
        const voiceUrl = sanitizeSafeUrl(preBody.payload?.voice_url || '', 600);
        if (!voiceUrl) {
          return res.status(400).json({ ok: false, error: 'Некорректная ссылка на голосовое' });
        }
        const groqKey = String(process.env.GROQ_API_KEY || '').trim();
        const openaiKey = String(process.env.OPENAI_API_KEY || '').trim();
        if (!groqKey && !openaiKey) {
          return res.status(200).json({ ok: false, error: 'Настройте GROQ_API_KEY или используйте iPhone для офлайн-распознавания речи' });
        }
        try {
          const audioResp = await fetch(voiceUrl);
          if (!audioResp.ok) throw new Error('download_failed');
          const ab = await audioResp.arrayBuffer();
          const form = new FormData();
          form.append('file', new Blob([ab], { type: 'audio/mp4' }), 'voice.m4a');
          form.append('model', groqKey ? 'whisper-large-v3-turbo' : 'whisper-1');
          form.append('language', 'ru');
          const endpoint = groqKey
            ? 'https://api.groq.com/openai/v1/audio/transcriptions'
            : 'https://api.openai.com/v1/audio/transcriptions';
          const sttResp = await fetch(endpoint, {
            method: 'POST',
            headers: { Authorization: `Bearer ${groqKey || openaiKey}` },
            body: form
          });
          const sttData = await sttResp.json();
          const text = String(sttData?.text || '').trim().slice(0, 800);
          if (!text) return res.status(200).json({ ok: false, error: 'Речь не распознана' });
          return res.status(200).json({ ok: true, text });
        } catch {
          return res.status(200).json({ ok: false, error: 'Не удалось распознать голосовое сообщение' });
        }
      }

      if (preBody.action === 'translate_lyrics') {
        const hasClientHdr = String(req.headers['x-koda-client'] || '').trim() === 'koda-native-v5';
        if (!tgId && !hasClientHdr) {
          return res.status(403).json({ ok: false, error: 'Forbidden' });
        }
        const rawLines = Array.isArray(preBody.payload?.lines) ? preBody.payload.lines : [];
        if (!rawLines.length || rawLines.length > 160) {
          return res.status(400).json({ ok: false, error: 'Некорректный список строк для перевода' });
        }
        const translations = await translateLyricsLinesToRu(rawLines);
        return res.status(200).json({ ok: true, translations });
      }

      if (preBody.action === 'recognize_audio') {
        const hasClientHdr = String(req.headers['x-koda-client'] || '').trim() === 'koda-native-v5';
        if (!tgId && !hasClientHdr) {
          return res.status(403).json({ ok: false, error: 'Forbidden' });
        }
        const b64 = String(preBody.payload?.audio_base64 || '').trim();
        if (b64.length < 1000 || b64.length > 1600000) {
          return res.status(400).json({ ok: false, error: 'Слишком короткий или повреждённый фрагмент записи' });
        }
        const auddToken = String(process.env.AUDD_API_TOKEN || 'test').trim();
        try {
          const audioBuf = Buffer.from(b64, 'base64');
          const form = new FormData();
          form.append('api_token', auddToken);
          form.append('return', 'apple_music,deezer');
          form.append('file', new Blob([audioBuf], { type: 'audio/mp4' }), 'clip.m4a');
          const r = await fetch('https://api.audd.io/', {
            method: 'POST',
            body: form
          });
          const data = await r.json();
          if (data && data.status === 'error') {
            const msg = String(data.error?.error_message || 'Сервис распознавания временно недоступен');
            return res.status(200).json({ ok: false, found: false, error: msg });
          }
          const match = data && data.result && data.result.title ? data.result : null;
          if (!match) {
            return res.status(200).json({ ok: true, found: false });
          }
          const cover =
            match.apple_music?.artwork?.url?.replace('{w}', '600').replace('{h}', '600') ||
            match.deezer?.album?.cover_big ||
            match.deezer?.album?.cover_medium ||
            '';
          return res.status(200).json({
            ok: true,
            found: true,
            track: {
              title: String(match.title || '').slice(0, 140),
              artist: String(match.artist || '').slice(0, 140),
              album: String(match.album || '').slice(0, 120),
              cover: sanitizeSafeUrl(cover)
            }
          });
        } catch {
          return res.status(200).json({ ok: false, found: false, error: 'Не удалось связаться с сервисом распознавания' });
        }
      }

      if (preBody.action === 'exchange_login_code') {
        const code = String(preBody.payload?.code || '').replace(/\D+/g, '').trim();
        if (code.length !== 6) {
          return res.status(400).json({ ok: false, error: 'Введите 6-значный код из бота @koda_music_app_bot' });
        }
        const sys = await getSystemRow(supabase);
        const now = Date.now();
        const rl = (sys.tp && typeof sys.tp.login_code_rl === 'object' && sys.tp.login_code_rl) ? sys.tp.login_code_rl : { fails: 0, reset_at: 0 };
        const rlActive = Number(rl.reset_at || 0) > now;
        if (rlActive && Number(rl.fails || 0) >= 10) {
          return res.status(429).json({ ok: false, error: 'Слишком много неверных попыток. Повторите через 5 минут.' });
        }
        const prevCodes = (sys.tp && typeof sys.tp.login_codes === 'object' && sys.tp.login_codes) ? { ...sys.tp.login_codes } : {};
        const entry = prevCodes[code];
        if (!entry || !entry.user || !entry.user.id || Number(entry.exp || 0) < now) {
          const nextRl = rlActive
            ? { fails: Number(rl.fails || 0) + 1, reset_at: Number(rl.reset_at) }
            : { fails: 1, reset_at: now + 5 * 60 * 1000 };
          await saveSystemRow(supabase, null, { login_code_rl: nextRl });
          return res.status(400).json({ ok: false, error: 'Код неверный или устарел. Получите новый командой /login в боте.' });
        }
        delete prevCodes[code];
        const cleanCodes = {};
        for (const [k, v] of Object.entries(prevCodes)) {
          if (v && Number(v.exp || 0) > now) cleanCodes[k] = v;
        }
        await saveSystemRow(supabase, null, { login_codes: cleanCodes, login_code_rl: { fails: 0, reset_at: 0 } });

        const u = entry.user;
        const { data: existingRow } = await supabase.from('koda_users').select('display_name, username, avatar_url').eq('tg_id', Number(u.id)).maybeSingle();
        const mergedUser = {
          id: Number(u.id),
          first_name: u.first_name || (existingRow?.display_name || ''),
          last_name: u.last_name || '',
          username: u.username || String(existingRow?.username || '').replace(/^@+/, ''),
          photo_url: u.photo_url || existingRow?.avatar_url || ''
        };
        const sessionToken = signAppSessionToken(mergedUser);
        return res.status(200).json({ ok: true, session_token: sessionToken, user: mergedUser });
      }
    }

    if (!tgId) {
      return res.status(401).json({ error: 'Invalid Telegram session (' + authReason + ')', auth_reason: authReason });
    }

    // 5B. Admin Dashboard GET (only for ADMIN_TG_ID)
    if (req.method === 'GET' && req.query && req.query.admin_dashboard) {
      if (!isAdmin) {
        return res.status(403).json({ error: 'Доступ запрещён (только для администратора)' });
      }
      const [sys, usersRes] = await Promise.all([
        getSystemRow(supabase),
        supabase
          .from('koda_users')
          .select('*')
          .gt('tg_id', 0)
          .limit(400)
      ]);
      const allUsers = usersRes.data || [];
      const applications = [];
      for (const u of allUsers) {
        const av = u.taste_profile?.artist_verification;
        if (av && av.status) {
          applications.push({
            tg_id: Number(u.tg_id),
            display_name: u.display_name || u.username || ('User ' + u.tg_id),
            username: u.username || '',
            avatar_url: u.avatar_url || '',
            ...av
          });
        }
      }
      // Pending first, then newest
      applications.sort((a, b) => {
        const rank = s => (s === 'pending' ? 0 : s === 'approved' ? 1 : 2);
        if (rank(a.status) !== rank(b.status)) return rank(a.status) - rank(b.status);
        return Number(b.applied_at || 0) - Number(a.applied_at || 0);
      });

      const releases = sys.releases.map(formatPublicRelease);
      return res.status(200).json({
        system_config: sys.settings,
        env_maintenance: sys.env_maintenance,
        artist_applications: applications,
        releases,
        stats: {
          total_users: allUsers.length,
          pending_artists: applications.filter(a => a.status === 'pending').length,
          approved_artists: applications.filter(a => a.status === 'approved').length,
          pending_tracks: releases.filter(r => r.status === 'pending').length,
          approved_tracks: releases.filter(r => r.status === 'approved').length
        }
      });
    }

    // 6. Main GET: load current user's complete KODA state + friends + artist studio + system config
    if (req.method === 'GET') {
      const [userRes, likesRows, playlistsRes, communityPlaylists, sys] = await Promise.all([
        supabase.from('koda_users').select('*').eq('tg_id', tgId).maybeSingle(),
        fetchAllLikesForUser(supabase, tgId, 2000),
        supabase.from('koda_playlists').select('*').eq('tg_id', tgId).limit(80),
        fetchCommunityPlaylists(supabase, tgId, ''),
        getSystemRow(supabase)
      ]);
      const likesRes = { data: likesRows };

      const tgFullName = [tgUser.first_name, tgUser.last_name].filter(Boolean).join(' ').trim() || tgUser.username || 'User';
      const tgHandle = tgUser.username ? `@${tgUser.username}` : '';
      if (!userRes.data) {
        const { error: insErr } = await supabase.from('koda_users').upsert({
          tg_id: tgId,
          username: tgHandle,
          display_name: tgFullName,
          avatar_url: tgUser.photo_url || '',
          updated_at: new Date().toISOString()
        }, { onConflict: 'tg_id', ignoreDuplicates: true });
        if (insErr) {
          await supabase.from('koda_users').upsert({
            tg_id: tgId,
            username: tgHandle,
            display_name: tgFullName
          }, { onConflict: 'tg_id', ignoreDuplicates: true });
        }
      } else {
        const patch = {};
        if (!userRes.data.username && tgHandle) patch.username = tgHandle;
        if ((!userRes.data.display_name || userRes.data.display_name === 'User') && tgFullName) patch.display_name = tgFullName;
        if (!userRes.data.avatar_url && tgUser.photo_url) patch.avatar_url = tgUser.photo_url;
        if (Object.keys(patch).length) {
          patch.updated_at = new Date().toISOString();
          await supabase.from('koda_users').update(patch).eq('tg_id', tgId);
          Object.assign(userRes.data, patch);
        }
      }

      const tasteProfile = userRes.data?.taste_profile || {};
      const savedIds = Array.isArray(tasteProfile.saved_playlist_ids) ? tasteProfile.saved_playlist_ids : [];
      const favoriteArtists = Array.isArray(tasteProfile.favorite_artists) ? tasteProfile.favorite_artists : [];
      const friendIds = Array.isArray(tasteProfile.friend_ids) ? tasteProfile.friend_ids : [];
      const rawIncomingReqs = Array.isArray(tasteProfile.incoming_friend_requests) ? tasteProfile.incoming_friend_requests : [];
      const incomingReqIds = [...new Set(rawIncomingReqs.map(r => Number(typeof r === 'object' ? r?.tg_id : r)).filter(id => id > 0 && !friendIds.map(Number).includes(id)))];
      const outgoingReqIds = [...new Set((Array.isArray(tasteProfile.outgoing_friend_requests) ? tasteProfile.outgoing_friend_requests : []).map(Number).filter(id => id > 0 && !friendIds.map(Number).includes(id)))];
      const notifications = (Array.isArray(tasteProfile.notifications) ? tasteProfile.notifications : []).slice(0, 40);
      const artistVerification = tasteProfile.artist_verification || null;

      const myReleases = sys.releases
        .filter(r => r && Number(r.tg_id) === tgId)
        .map(formatPublicRelease);
      const approvedReleases = sys.releases
        .filter(r => r && r.status === 'approved' && r.audio_url)
        .map(formatPublicRelease)
        .slice(0, 60);

      const [savedPlaylists, friends, incomingRequestUsers] = await Promise.all([
        (async () => {
          if (!savedIds.length) return [];
          const { data: savedRows } = await supabase.from('koda_playlists').select('*').in('id', savedIds);
          const enriched = await attachAuthorsToPlaylists(supabase, savedRows || [], false);
          const byId = Object.fromEntries(enriched.map(p => [p.id, p]));
          return savedIds.map(id => byId[id]).filter(Boolean);
        })(),
        fetchFriendsByIds(supabase, friendIds),
        fetchFriendsByIds(supabase, incomingReqIds)
      ]);

      const linkedGoogleInfo = tasteProfile.linked_google && typeof tasteProfile.linked_google === 'object'
        ? tasteProfile.linked_google
        : null;
      const isGooglePrimary = tgId >= 900000000000;

      return res.status(200).json({
        is_admin: isAdmin,
        linked_accounts: {
          telegram: !isGooglePrimary,
          google: isGooglePrimary || Boolean(linkedGoogleInfo),
          google_email: String(linkedGoogleInfo?.email || '')
        },
        system: {
          maintenance: Boolean(sys.settings.maintenance),
          title: sys.settings.maintenance_title,
          message: sys.settings.maintenance_message,
          eta: sys.settings.maintenance_eta,
          auto_approve_tracks: Boolean(sys.settings.auto_approve_tracks)
        },
        profile: userRes.data
          ? {
              ...(tasteProfile.profile_custom && typeof tasteProfile.profile_custom === 'object' ? tasteProfile.profile_custom : {}),
              ...userRes.data
            }
          : {
              tg_id: tgId,
              display_name: tgFullName,
              username: tgHandle,
              avatar_url: tgUser.photo_url || ''
            },
        artist_verification: artistVerification,
        my_releases: myReleases,
        approved_releases: approvedReleases,
        likes: (() => {
          const rows = (likesRes.data || [])
            .slice()
            .sort((a, b) => (Date.parse(b.created_at || '') || 0) - (Date.parse(a.created_at || '') || 0))
            .map(r => r.track_data)
            .filter(Boolean);
          if (rows.length) return rows;
          return Array.isArray(tasteProfile.likes_mirror) ? tasteProfile.likes_mirror : [];
        })(),
        playlists: (() => {
          const rows = (playlistsRes.data || [])
            .slice()
            .sort((a, b) => (Date.parse(b.updated_at || '') || 0) - (Date.parse(a.updated_at || '') || 0));
          if (rows.length) return rows;
          return Array.isArray(tasteProfile.playlists_mirror) ? tasteProfile.playlists_mirror : [];
        })(),
        saved_playlists: savedPlaylists,
        community_playlists: communityPlaylists,
        favorite_artists: favoriteArtists,
        friends,
        incoming_friend_requests: incomingRequestUsers.map(u => {
          const meta = rawIncomingReqs.find(r => Number(typeof r === 'object' ? r?.tg_id : r) === u.tg_id);
          return { ...u, created_at: Number((typeof meta === 'object' ? meta?.created_at : 0) || Date.now()) };
        }),
        outgoing_friend_requests: outgoingReqIds,
        notifications
      });
    }

    // 7. POST mutations
    if (req.method === 'POST') {
      const { action, payload } = req.body || {};

      await supabase.from('koda_users').upsert({
        tg_id: tgId,
        username: tgUser.username ? `@${tgUser.username}` : null,
        display_name: [tgUser.first_name, tgUser.last_name].filter(Boolean).join(' ') || 'User',
        avatar_url: tgUser.photo_url || '',
        updated_at: new Date().toISOString()
      }, { onConflict: 'tg_id', ignoreDuplicates: true });

      if (action === 'jam_create') {
        const sys = await getSystemRow(supabase);
        const now = Date.now();
        const rooms = pruneJamRooms(sys.tp?.jam_rooms, now);
        const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
        let code = '';
        for (let t = 0; t < 16; t++) {
          let cand = '';
          const bytes = crypto.randomBytes(6);
          for (let i = 0; i < 6; i++) cand += alphabet[bytes[i] % alphabet.length];
          if (!rooms[cand]) { code = cand; break; }
        }
        const { data: uRow } = await supabase.from('koda_users').select('display_name, avatar_url').eq('tg_id', tgId).maybeSingle();
        const hostName = uRow?.display_name || [tgUser.first_name, tgUser.last_name].filter(Boolean).join(' ') || 'Слушатель KODA';
        const hostAvatar = uRow?.avatar_url || tgUser.photo_url || '';
        const tr = payload?.track ? compactTrackForMirror(payload.track) : null;
        const queue = Array.isArray(payload?.queue) ? payload.queue.map(compactTrackForMirror).filter(Boolean).slice(0, 20) : (tr ? [tr] : []);
        const room = {
          code,
          host_tg_id: tgId,
          host_name: String(hostName).slice(0, 48),
          host_avatar: hostAvatar,
          title: String(payload?.title || `Эфир · ${hostName}`).slice(0, 64),
          is_public: payload?.is_public === true,
          max_members: Math.max(2, Math.min(16, Number(payload?.max_members || 8))),
          track: tr,
          queue,
          queue_index: Math.max(0, Math.min(Math.max(0, queue.length - 1), Number(payload?.queue_index || 0))),
          position_sec: Math.max(0, Math.min(86400, Math.round(Number(payload?.position_sec || 0)))),
          is_playing: Boolean(payload?.is_playing),
          rev: 1,
          updated_at: now,
          last_reaction: null,
          members: [{ tg_id: tgId, name: String(hostName).slice(0, 48), avatar_url: hostAvatar, last_seen: now }]
        };
        rooms[code] = room;
        await saveSystemRow(supabase, null, { jam_rooms: rooms });
        return res.status(200).json({ ok: true, room: normalizeJamRoom(room) });
      }

      if (action === 'jam_join') {
        const rawCode = String(payload?.code || '').trim().toUpperCase().replace(/[^A-Z0-9]/g, '').slice(0, 8);
        const friendHostId = Number(payload?.host_tg_id || 0);
        const sys = await getSystemRow(supabase);
        const now = Date.now();
        const rooms = pruneJamRooms(sys.tp?.jam_rooms, now);
        let room = rawCode ? rooms[rawCode] : null;
        if (!room && friendHostId > 0) {
          room = Object.values(rooms).find(r => Number(r.host_tg_id) === friendHostId) || null;
        }
        if (!room) {
          return res.status(404).json({ ok: false, error: 'Комната Jam не найдена или уже закрыта' });
        }
        const { data: uRow } = await supabase.from('koda_users').select('display_name, avatar_url').eq('tg_id', tgId).maybeSingle();
        const myName = uRow?.display_name || [tgUser.first_name, tgUser.last_name].filter(Boolean).join(' ') || 'Слушатель';
        const myAvatar = uRow?.avatar_url || tgUser.photo_url || '';
        const maxSlots = Math.max(2, Math.min(16, Number(room.max_members || 8)));
        const prevMembers = (Array.isArray(room.members) ? room.members : []).filter(m => Number(m.tg_id) !== tgId && (now - Number(m.last_seen || 0)) < 30 * 60 * 1000);
        if (prevMembers.length >= maxSlots && Number(room.host_tg_id) !== tgId) {
          return res.status(409).json({ ok: false, error: `Комната заполнена (${maxSlots}/${maxSlots})` });
        }
        room.members = [...prevMembers, { tg_id: tgId, name: String(myName).slice(0, 48), avatar_url: myAvatar, last_seen: now }].slice(0, maxSlots);
        room.updated_at = now;
        rooms[room.code] = room;
        await saveSystemRow(supabase, null, { jam_rooms: rooms });
        return res.status(200).json({ ok: true, room: normalizeJamRoom(room) });
      }

      if (action === 'jam_sync') {
        const code = String(payload?.code || '').trim().toUpperCase().replace(/[^A-Z0-9]/g, '').slice(0, 8);
        const sys = await getSystemRow(supabase);
        const now = Date.now();
        const rooms = pruneJamRooms(sys.tp?.jam_rooms, now);
        const room = rooms[code];
        if (!room) return res.status(404).json({ ok: false, error: 'Комната Jam закрыта' });
        const isMember = Number(room.host_tg_id) === tgId || (Array.isArray(room.members) && room.members.some(m => Number(m.tg_id) === tgId));
        if (!isMember) return res.status(403).json({ ok: false, error: 'Вы не участник этого Jam' });

        if (payload?.track) room.track = compactTrackForMirror(payload.track);
        if (Array.isArray(payload?.queue)) {
          room.queue = payload.queue.map(compactTrackForMirror).filter(Boolean).slice(0, 20);
        }
        if (payload?.queue_index !== undefined) {
          room.queue_index = Math.max(0, Math.min(Math.max(0, (room.queue?.length || 1) - 1), Number(payload.queue_index || 0)));
        }
        if (payload?.position_sec !== undefined) {
          room.position_sec = Math.max(0, Math.min(86400, Math.round(Number(payload.position_sec || 0))));
        }
        if (payload?.is_playing !== undefined) {
          room.is_playing = Boolean(payload.is_playing);
        }
        room.rev = Number(room.rev || 1) + 1;
        room.updated_at = now;
        if (Array.isArray(room.members)) {
          room.members = room.members.map(m => Number(m.tg_id) === tgId ? { ...m, last_seen: now } : m);
        }
        rooms[code] = room;
        await saveSystemRow(supabase, null, { jam_rooms: rooms });
        return res.status(200).json({ ok: true, room: normalizeJamRoom(room) });
      }

      if (action === 'jam_state') {
        const code = String(payload?.code || '').trim().toUpperCase().replace(/[^A-Z0-9]/g, '').slice(0, 8);
        const sys = await getSystemRow(supabase);
        const now = Date.now();
        const rooms = pruneJamRooms(sys.tp?.jam_rooms, now);
        const room = rooms[code];
        if (!room) return res.status(404).json({ ok: false, error: 'Комната Jam завершена' });
        const isMember = Number(room.host_tg_id) === tgId || (Array.isArray(room.members) && room.members.some(m => Number(m.tg_id) === tgId));
        if (!isMember) return res.status(403).json({ ok: false, error: 'Вы не участник этого Jam' });
        return res.status(200).json({ ok: true, room: normalizeJamRoom(room) });
      }

      if (action === 'jam_toggle_public') {
        const code = String(payload?.code || '').trim().toUpperCase().replace(/[^A-Z0-9]/g, '').slice(0, 8);
        const sys = await getSystemRow(supabase);
        const now = Date.now();
        const rooms = pruneJamRooms(sys.tp?.jam_rooms, now);
        const room = rooms[code];
        if (!room) return res.status(404).json({ ok: false, error: 'Комната Jam закрыта' });
        if (Number(room.host_tg_id) !== tgId) return res.status(403).json({ ok: false, error: 'Только создатель может менять видимость' });
        room.is_public = payload?.is_public === true;
        room.updated_at = now;
        rooms[code] = room;
        await saveSystemRow(supabase, null, { jam_rooms: rooms });
        return res.status(200).json({ ok: true, room: normalizeJamRoom(room) });
      }

      if (action === 'jam_react') {
        const code = String(payload?.code || '').trim().toUpperCase().replace(/[^A-Z0-9]/g, '').slice(0, 8);
        const sys = await getSystemRow(supabase);
        const now = Date.now();
        const rooms = pruneJamRooms(sys.tp?.jam_rooms, now);
        const room = rooms[code];
        if (!room) return res.status(404).json({ ok: false, error: 'Комната Jam закрыта' });
        const isMember = Number(room.host_tg_id) === tgId || (Array.isArray(room.members) && room.members.some(m => Number(m.tg_id) === tgId));
        if (!isMember) return res.status(403).json({ ok: false, error: 'Вы не участник этого Jam' });
        const { data: uRow } = await supabase.from('koda_users').select('display_name').eq('tg_id', tgId).maybeSingle();
        const senderName = uRow?.display_name || [tgUser.first_name, tgUser.last_name].filter(Boolean).join(' ') || 'Слушатель';
        const rawColor = String(payload?.color_hex || '#C5FB06').trim();
        const colorHex = /^#[0-9a-fA-F]{6}$/.test(rawColor) ? rawColor : '#C5FB06';
        room.last_reaction = {
          id: `rx_${now}_${crypto.randomBytes(3).toString('hex')}`,
          sender_tg_id: tgId,
          sender_name: String(senderName).slice(0, 48),
          color_hex: colorHex,
          lyric_line: String(payload?.lyric_line || '').trim().slice(0, 140),
          ts: now
        };
        room.updated_at = now;
        rooms[code] = room;
        await saveSystemRow(supabase, null, { jam_rooms: rooms });
        return res.status(200).json({ ok: true, room: normalizeJamRoom(room) });
      }

      if (action === 'jam_leave') {
        const code = String(payload?.code || '').trim().toUpperCase().replace(/[^A-Z0-9]/g, '').slice(0, 8);
        const sys = await getSystemRow(supabase);
        const now = Date.now();
        const rooms = pruneJamRooms(sys.tp?.jam_rooms, now);
        const room = rooms[code];
        if (room) {
          if (Number(room.host_tg_id) === tgId) {
            delete rooms[code];
          } else if (Array.isArray(room.members)) {
            room.members = room.members.filter(m => Number(m.tg_id) !== tgId);
            rooms[code] = room;
          }
          await saveSystemRow(supabase, null, { jam_rooms: rooms });
        }
        return res.status(200).json({ ok: true });
      }

      /* ==================== KODA NEWS (ADMIN POST & DELETE) & COMMUNITY CHAT ==================== */
      if (action === 'admin_post_news') {
        if (!isAdmin) return res.status(403).json({ ok: false, error: 'Только для администратора' });
        const title = String(payload?.title || '').trim().slice(0, 100);
        const text = String(payload?.text || '').trim().slice(0, 1200);
        const tag = String(payload?.tag || 'KODA').trim().slice(0, 24);
        const track = payload?.track ? compactTrackForMirror(payload.track) : null;
        if (!title && !text) return res.status(400).json({ ok: false, error: 'Введите текст новости' });
        const sys = await getSystemRow(supabase);
        const prevNews = Array.isArray(sys.tp?.koda_news) ? sys.tp.koda_news : [];
        const post = {
          id: `news_${Date.now()}_${crypto.randomBytes(2).toString('hex')}`,
          title: title || 'Новости KODA',
          text,
          tag,
          track,
          author_tg_id: tgId,
          created_at: Date.now()
        };
        const nextNews = [post, ...prevNews].slice(0, 50);
        await saveSystemRow(supabase, null, { koda_news: nextNews });
        return res.status(200).json({ ok: true, news: nextNews });
      }

      if (action === 'admin_delete_news') {
        if (!isAdmin) return res.status(403).json({ ok: false, error: 'Только для администратора' });
        const delId = String(payload?.id || '').trim();
        const sys = await getSystemRow(supabase);
        const prevNews = Array.isArray(sys.tp?.koda_news) ? sys.tp.koda_news : [];
        const nextNews = prevNews.filter(n => n && n.id !== delId);
        await saveSystemRow(supabase, null, { koda_news: nextNews });
        return res.status(200).json({ ok: true, news: nextNews });
      }

      if (action === 'chat_upload_media') {
        const rawKind = String(payload?.kind || 'photo').trim().toLowerCase();
        const kind = ['voice', 'photo', 'sticker', 'gif'].includes(rawKind) ? rawKind : 'photo';
        const b64 = String(payload?.base64 || '').trim().replace(/^data:[^;]+;base64,/i, '');
        if (b64.length < 120 || b64.length > 4200000) {
          return res.status(400).json({ ok: false, error: 'Файл слишком большой или повреждён (макс. ~3 МБ)' });
        }
        const buf = Buffer.from(b64, 'base64');
        const rawExt = String(payload?.ext || '').trim().toLowerCase().replace(/[^a-z0-9]/g, '');
        let ext = 'jpg';
        let contentType = 'image/jpeg';
        if (kind === 'voice') {
          ext = 'm4a';
          contentType = 'audio/mp4';
        } else if (kind === 'gif' || rawExt === 'gif' || (buf[0] === 0x47 && buf[1] === 0x49 && buf[2] === 0x46)) {
          ext = 'gif';
          contentType = 'image/gif';
        } else if (rawExt === 'webp' || (buf[0] === 0x52 && buf[1] === 0x49 && buf[2] === 0x46 && buf[3] === 0x46 && buf[8] === 0x57 && buf[9] === 0x45)) {
          ext = 'webp';
          contentType = 'image/webp';
        } else if (rawExt === 'png' || (buf[0] === 0x89 && buf[1] === 0x50 && buf[2] === 0x4E && buf[3] === 0x47)) {
          ext = 'png';
          contentType = 'image/png';
        }
        try {
          const bucket = await ensureAudioBucket(supabase);
          const rand = crypto.randomBytes(4).toString('hex');
          const storagePath = `chat_media/${kind}/${tgId}_${Date.now()}_${rand}.${ext}`;
          const { error: upErr } = await supabase.storage
            .from(bucket)
            .upload(storagePath, buf, { contentType, upsert: false });
          if (!upErr) {
            const supabaseUrl = (process.env.SUPABASE_URL || '').replace(/\/$/, '');
            const publicUrl = `${supabaseUrl}/storage/v1/object/public/${bucket}/${storagePath}`;
            return res.status(200).json({ ok: true, url: publicUrl, ext });
          }
        } catch (e) {
          console.error('[koda_library] chat_upload_media warning:', e?.message || e);
        }
        if (kind !== 'voice' && b64.length <= 550000) {
          return res.status(200).json({ ok: true, url: `data:${contentType};base64,${b64}`, ext });
        }
        return res.status(500).json({ ok: false, error: 'Не удалось загрузить медиафайл' });
      }

      if (action === 'stickers_list') {
        const { data: uRow } = await supabase.from('koda_users').select('taste_profile').eq('tg_id', tgId).maybeSingle();
        const stickers = Array.isArray(uRow?.taste_profile?.custom_stickers) ? uRow.taste_profile.custom_stickers : [];
        return res.status(200).json({ ok: true, stickers });
      }

      if (action === 'stickers_add') {
        const url = sanitizeMediaOrImageUrl(payload?.url || '', 550000);
        if (!url) return res.status(400).json({ ok: false, error: 'Некорректная ссылка на стикер' });
        const { data: uRow } = await supabase.from('koda_users').select('taste_profile').eq('tg_id', tgId).maybeSingle();
        const tp = uRow?.taste_profile || {};
        const prev = Array.isArray(tp.custom_stickers) ? tp.custom_stickers : [];
        const isAnimated = payload?.is_animated === true || /\.gif(\?|$)/i.test(url) || /\.webp(\?|$)/i.test(url) || url.startsWith('data:image/gif');
        const item = {
          id: `stk_${Date.now()}_${crypto.randomBytes(2).toString('hex')}`,
          url,
          is_animated: isAnimated,
          created_at: Date.now()
        };
        const next = [item, ...prev.filter(x => x && x.url !== url)].slice(0, 48);
        await supabase.from('koda_users').update({
          taste_profile: { ...tp, custom_stickers: next },
          updated_at: new Date().toISOString()
        }).eq('tg_id', tgId);
        return res.status(200).json({ ok: true, stickers: next });
      }

      if (action === 'stickers_delete') {
        const delId = String(payload?.id || '').trim();
        const { data: uRow } = await supabase.from('koda_users').select('taste_profile').eq('tg_id', tgId).maybeSingle();
        const tp = uRow?.taste_profile || {};
        const prev = Array.isArray(tp.custom_stickers) ? tp.custom_stickers : [];
        const next = prev.filter(x => x && x.id !== delId);
        await supabase.from('koda_users').update({
          taste_profile: { ...tp, custom_stickers: next },
          updated_at: new Date().toISOString()
        }).eq('tg_id', tgId);
        return res.status(200).json({ ok: true, stickers: next });
      }

      if (action === 'community_chat_send') {
        const text = String(payload?.text || '').trim().slice(0, 500);
        const track = payload?.track ? compactTrackForMirror(payload.track) : null;
        const stickerUrl = sanitizeMediaOrImageUrl(payload?.sticker_url || '', 550000);
        const gifUrl = sanitizeSafeUrl(payload?.gif_url || '', 600);
        const imageUrl = sanitizeMediaOrImageUrl(payload?.image_url || '', 550000);
        const voiceUrl = sanitizeSafeUrl(payload?.voice_url || '', 600);
        const voiceDuration = Math.max(0, Math.min(180, Math.round(Number(payload?.voice_duration || 0))));
        const voiceTranscript = String(payload?.voice_transcript || '').trim().slice(0, 600);
        if (!text && !track && !stickerUrl && !gifUrl && !imageUrl && !voiceUrl) {
          return res.status(400).json({ ok: false, error: 'Пустое сообщение' });
        }
        const { data: uRow } = await supabase.from('koda_users').select('display_name, avatar_url').eq('tg_id', tgId).maybeSingle();
        const senderName = uRow?.display_name || [tgUser.first_name, tgUser.last_name].filter(Boolean).join(' ') || 'Слушатель';
        const sys = await getSystemRow(supabase);
        const prevChat = Array.isArray(sys.tp?.community_chat) ? sys.tp.community_chat : [];
        const msg = {
          id: `cm_${Date.now()}_${crypto.randomBytes(2).toString('hex')}`,
          sender_tg_id: tgId,
          sender_name: String(senderName).slice(0, 48),
          avatar_url: String(uRow?.avatar_url || tgUser.photo_url || '').slice(0, 400),
          is_admin: isAdmin,
          text,
          track,
          sticker_url: stickerUrl,
          gif_url: gifUrl,
          image_url: imageUrl,
          voice_url: voiceUrl,
          voice_duration: voiceDuration,
          voice_transcript: voiceTranscript,
          reactions: {},
          reply_to_sender: String(payload?.reply_to_sender || '').trim().slice(0, 48),
          reply_to_text: String(payload?.reply_to_text || '').trim().slice(0, 120),
          created_at: Date.now()
        };
        const nextChat = [...prevChat, msg].slice(-80);
        await saveSystemRow(supabase, null, { community_chat: nextChat });
        return res.status(200).json({ ok: true, messages: nextChat });
      }

      if (action === 'community_chat_react') {
        const msgId = String(payload?.id || '').trim();
        const rx = String(payload?.reaction || '').trim().toLowerCase().replace(/[^a-z0-9_]/g, '').slice(0, 20);
        if (!msgId || !rx) return res.status(400).json({ ok: false, error: 'Некорректная реакция' });
        const sys = await getSystemRow(supabase);
        const prevChat = Array.isArray(sys.tp?.community_chat) ? sys.tp.community_chat : [];
        const nextChat = prevChat.map(m => {
          if (!m || m.id !== msgId) return m;
          const curRx = (m.reactions && typeof m.reactions === 'object') ? { ...m.reactions } : {};
          const list = Array.isArray(curRx[rx]) ? curRx[rx].map(Number) : [];
          if (list.includes(tgId)) {
            const filtered = list.filter(id => id !== tgId);
            if (filtered.length) curRx[rx] = filtered; else delete curRx[rx];
          } else {
            curRx[rx] = [...list, tgId].slice(0, 50);
          }
          return { ...m, reactions: curRx };
        });
        await saveSystemRow(supabase, null, { community_chat: nextChat });
        return res.status(200).json({ ok: true, messages: nextChat });
      }

      if (action === 'community_chat_save_transcript') {
        const msgId = String(payload?.id || '').trim();
        const transcript = String(payload?.transcript || '').trim().slice(0, 600);
        if (!msgId || !transcript) return res.status(400).json({ ok: false, error: 'Пустая расшифровка' });
        const sys = await getSystemRow(supabase);
        const prevChat = Array.isArray(sys.tp?.community_chat) ? sys.tp.community_chat : [];
        const nextChat = prevChat.map(m => (m && m.id === msgId ? { ...m, voice_transcript: transcript } : m));
        await saveSystemRow(supabase, null, { community_chat: nextChat });
        return res.status(200).json({ ok: true, messages: nextChat });
      }

      if (action === 'community_chat_delete') {
        const delId = String(payload?.id || '').trim();
        const sys = await getSystemRow(supabase);
        const prevChat = Array.isArray(sys.tp?.community_chat) ? sys.tp.community_chat : [];
        const target = prevChat.find(m => m && m.id === delId);
        if (!target) return res.status(404).json({ ok: false, error: 'Сообщение не найдено' });
        if (!isAdmin && Number(target.sender_tg_id) !== tgId) {
          return res.status(403).json({ ok: false, error: 'Нет прав на удаление' });
        }
        const nextChat = prevChat.filter(m => m && m.id !== delId);
        await saveSystemRow(supabase, null, { community_chat: nextChat });
        return res.status(200).json({ ok: true, messages: nextChat });
      }

      /* ==================== PRIVATE DIRECT MESSAGES (FRIENDS DM) ==================== */
      if (action === 'dm_threads') {
        const sys = await getSystemRow(supabase);
        const allThreads = (sys.tp?.dm_threads && typeof sys.tp.dm_threads === 'object') ? sys.tp.dm_threads : {};
        const myPeers = [];
        for (const [k, msgs] of Object.entries(allThreads)) {
          if (!Array.isArray(msgs) || !msgs.length) continue;
          const parts = k.split('_').map(Number);
          if (parts.length !== 2) continue;
          const [a, b] = parts;
          if (a !== tgId && b !== tgId) continue;
          const peerId = a === tgId ? b : a;
          const last = msgs[msgs.length - 1];
          myPeers.push({ peerId, last });
        }
        const peerIds = [...new Set(myPeers.map(x => x.peerId).filter(id => id > 0))];
        let usersById = {};
        if (peerIds.length) {
          const { data: uRows } = await supabase.from('koda_users').select('tg_id, display_name, username, avatar_url').in('tg_id', peerIds);
          for (const u of uRows || []) usersById[String(u.tg_id)] = u;
        }
        const threads = myPeers
          .map(({ peerId, last }) => {
            const u = usersById[String(peerId)] || {};
            return {
              peer_tg_id: peerId,
              peer_name: u.display_name || u.username || `User ${peerId}`,
              peer_username: u.username || '',
              peer_avatar: u.avatar_url || '',
              last_text: String(
                last?.text ||
                (last?.sticker_url || last?.sticker_id ? 'Стикер' :
                  (last?.gif_url ? 'GIF' :
                    (last?.voice_url ? `Голосовое (${last?.voice_duration || 0}с)` :
                      (last?.image_url ? 'Фотография' :
                        (last?.track ? `Трек: ${last.track.artist} — ${last.track.title}` : '')))))
              ).slice(0, 120),
              last_sender_tg_id: Number(last?.sender_tg_id || 0),
              updated_at: Number(last?.created_at || 0)
            };
          })
          .sort((a, b) => b.updated_at - a.updated_at)
          .slice(0, 40);
        return res.status(200).json({ ok: true, threads });
      }

      if (action === 'dm_messages') {
        const friendId = Number(payload?.friend_tg_id || 0);
        if (!Number.isFinite(friendId) || friendId <= 0 || friendId === tgId) {
          return res.status(400).json({ ok: false, error: 'Некорректный собеседник' });
        }
        const sys = await getSystemRow(supabase);
        const allThreads = (sys.tp?.dm_threads && typeof sys.tp.dm_threads === 'object') ? sys.tp.dm_threads : {};
        const allThemes = (sys.tp?.dm_themes && typeof sys.tp.dm_themes === 'object') ? sys.tp.dm_themes : {};
        const key = dmThreadKey(tgId, friendId);
        const messages = Array.isArray(allThreads[key]) ? allThreads[key].slice(-60) : [];
        const sharedTheme = (allThemes[key] && typeof allThemes[key] === 'object') ? allThemes[key] : null;
        return res.status(200).json({ ok: true, messages, shared_theme: sharedTheme });
      }

      if (action === 'dm_set_theme') {
        const friendId = Number(payload?.friend_tg_id || 0);
        if (!Number.isFinite(friendId) || friendId <= 0 || friendId === tgId) {
          return res.status(400).json({ ok: false, error: 'Некорректный собеседник' });
        }
        const sys = await getSystemRow(supabase);
        const allThemes = (sys.tp?.dm_themes && typeof sys.tp.dm_themes === 'object') ? { ...sys.tp.dm_themes } : {};
        const key = dmThreadKey(tgId, friendId);
        if (payload?.reset === true) {
          delete allThemes[key];
          await saveSystemRow(supabase, null, { dm_themes: allThemes });
          return res.status(200).json({ ok: true, shared_theme: null });
        }
        const rawAccent = String(payload?.accent_hex || '#C5FB06').trim();
        const accentHex = /^#[0-9a-fA-F]{6}$/.test(rawAccent) ? rawAccent : '#C5FB06';
        const wp = String(payload?.wallpaper || 'dots').trim();
        const wallpaper = ['dots', 'aura', 'matrix', 'waves', 'oled', 'photo'].includes(wp) ? wp : 'dots';
        const bgUrl = sanitizeMediaOrImageUrl(payload?.bg_image_url || '', 550000);
        const bgDim = Math.max(0.15, Math.min(0.85, Number(payload?.bg_dim ?? 0.58)));
        const bgBlur = Math.max(0, Math.min(20, Number(payload?.bg_blur ?? 0)));
        const rawBubbleHex = String(payload?.my_bubble_hex || '').trim();
        const myBubbleHex = /^#[0-9a-fA-F]{6}$/.test(rawBubbleHex) ? rawBubbleHex : '';
        const bs = String(payload?.bubble_style || 'glass').trim();
        const bubbleStyle = ['glass', 'gradient', 'solid', 'outline', 'dark'].includes(bs) ? bs : 'glass';
        const bubbleRadius = Math.max(6, Math.min(26, Math.round(Number(payload?.bubble_radius ?? 20))));
        const bubbleOpacity = Math.max(0.35, Math.min(1.0, Number(payload?.bubble_opacity ?? 0.94)));
        const bubbleTail = payload?.bubble_tail !== false;
        const isStyle = String(payload?.input_style || 'capsule').trim();
        const inputStyle = ['capsule', 'tinted', 'outline'].includes(isStyle) ? isStyle : 'capsule';
        const fontSize = Math.max(13, Math.min(17, Number(payload?.font_size ?? 14.5)));
        const { data: uRow } = await supabase.from('koda_users').select('display_name').eq('tg_id', tgId).maybeSingle();
        const themeObj = {
          accent_hex: accentHex,
          my_bubble_hex: myBubbleHex,
          wallpaper,
          bg_image_url: bgUrl,
          bg_dim: bgDim,
          bg_blur: bgBlur,
          bubble_style: bubbleStyle,
          bubble_radius: bubbleRadius,
          bubble_opacity: bubbleOpacity,
          bubble_tail: bubbleTail,
          input_style: inputStyle,
          font_size: fontSize,
          updated_by_name: String(uRow?.display_name || tgUser.first_name || 'Друг').slice(0, 48),
          updated_at: Date.now()
        };
        allThemes[key] = themeObj;
        await saveSystemRow(supabase, null, { dm_themes: allThemes });
        return res.status(200).json({ ok: true, shared_theme: themeObj });
      }

      if (action === 'dm_send') {
        const friendId = Number(payload?.friend_tg_id || 0);
        if (!Number.isFinite(friendId) || friendId <= 0 || friendId === tgId) {
          return res.status(400).json({ ok: false, error: 'Некорректный собеседник' });
        }
        const text = String(payload?.text || '').trim().slice(0, 600);
        const track = payload?.track ? compactTrackForMirror(payload.track) : null;
        const stickerUrl = sanitizeMediaOrImageUrl(payload?.sticker_url || '', 550000);
        const gifUrl = sanitizeSafeUrl(payload?.gif_url || '', 600);
        const imageUrl = sanitizeMediaOrImageUrl(payload?.image_url || '', 550000);
        const voiceUrl = sanitizeSafeUrl(payload?.voice_url || '', 600);
        const voiceDuration = Math.max(0, Math.min(180, Math.round(Number(payload?.voice_duration || 0))));
        const voiceTranscript = String(payload?.voice_transcript || '').trim().slice(0, 600);
        if (!text && !track && !stickerUrl && !gifUrl && !imageUrl && !voiceUrl) {
          return res.status(400).json({ ok: false, error: 'Пустое сообщение' });
        }
        const { data: uRow } = await supabase.from('koda_users').select('display_name, avatar_url').eq('tg_id', tgId).maybeSingle();
        const senderName = uRow?.display_name || [tgUser.first_name, tgUser.last_name].filter(Boolean).join(' ') || 'Слушатель';
        const sys = await getSystemRow(supabase);
        const allThreads = (sys.tp?.dm_threads && typeof sys.tp.dm_threads === 'object') ? { ...sys.tp.dm_threads } : {};
        const key = dmThreadKey(tgId, friendId);
        const prev = Array.isArray(allThreads[key]) ? allThreads[key] : [];
        const msg = {
          id: `dm_${Date.now()}_${crypto.randomBytes(2).toString('hex')}`,
          sender_tg_id: tgId,
          sender_name: String(senderName).slice(0, 48),
          avatar_url: String(uRow?.avatar_url || tgUser.photo_url || '').slice(0, 400),
          text,
          track,
          sticker_url: stickerUrl,
          gif_url: gifUrl,
          image_url: imageUrl,
          voice_url: voiceUrl,
          voice_duration: voiceDuration,
          voice_transcript: voiceTranscript,
          reactions: {},
          reply_to_sender: String(payload?.reply_to_sender || '').trim().slice(0, 48),
          reply_to_text: String(payload?.reply_to_text || '').trim().slice(0, 120),
          created_at: Date.now()
        };
        allThreads[key] = [...prev, msg].slice(-60);
        const tKeys = Object.keys(allThreads);
        if (tKeys.length > 180) {
          tKeys.sort((a, b) => {
            const la = Array.isArray(allThreads[a]) && allThreads[a].length ? Number(allThreads[a][allThreads[a].length - 1].created_at || 0) : 0;
            const lb = Array.isArray(allThreads[b]) && allThreads[b].length ? Number(allThreads[b][allThreads[b].length - 1].created_at || 0) : 0;
            return lb - la;
          });
          for (const oldK of tKeys.slice(180)) delete allThreads[oldK];
        }
        await saveSystemRow(supabase, null, { dm_threads: allThreads });
        return res.status(200).json({ ok: true, messages: allThreads[key] });
      }

      if (action === 'dm_react') {
        const friendId = Number(payload?.friend_tg_id || 0);
        const msgId = String(payload?.id || '').trim();
        const rx = String(payload?.reaction || '').trim().toLowerCase().replace(/[^a-z0-9_]/g, '').slice(0, 20);
        if (!Number.isFinite(friendId) || friendId <= 0 || !msgId || !rx) {
          return res.status(400).json({ ok: false, error: 'Некорректная реакция' });
        }
        const sys = await getSystemRow(supabase);
        const allThreads = (sys.tp?.dm_threads && typeof sys.tp.dm_threads === 'object') ? { ...sys.tp.dm_threads } : {};
        const key = dmThreadKey(tgId, friendId);
        const prev = Array.isArray(allThreads[key]) ? allThreads[key] : [];
        allThreads[key] = prev.map(m => {
          if (!m || m.id !== msgId) return m;
          const curRx = (m.reactions && typeof m.reactions === 'object') ? { ...m.reactions } : {};
          const list = Array.isArray(curRx[rx]) ? curRx[rx].map(Number) : [];
          if (list.includes(tgId)) {
            const filtered = list.filter(id => id !== tgId);
            if (filtered.length) curRx[rx] = filtered; else delete curRx[rx];
          } else {
            curRx[rx] = [...list, tgId].slice(0, 20);
          }
          return { ...m, reactions: curRx };
        });
        await saveSystemRow(supabase, null, { dm_threads: allThreads });
        return res.status(200).json({ ok: true, messages: allThreads[key] });
      }

      if (action === 'dm_save_transcript') {
        const friendId = Number(payload?.friend_tg_id || 0);
        const msgId = String(payload?.id || '').trim();
        const transcript = String(payload?.transcript || '').trim().slice(0, 600);
        if (!Number.isFinite(friendId) || friendId <= 0 || !msgId || !transcript) {
          return res.status(400).json({ ok: false, error: 'Пустая расшифровка' });
        }
        const sys = await getSystemRow(supabase);
        const allThreads = (sys.tp?.dm_threads && typeof sys.tp.dm_threads === 'object') ? { ...sys.tp.dm_threads } : {};
        const key = dmThreadKey(tgId, friendId);
        const prev = Array.isArray(allThreads[key]) ? allThreads[key] : [];
        allThreads[key] = prev.map(m => (m && m.id === msgId ? { ...m, voice_transcript: transcript } : m));
        await saveSystemRow(supabase, null, { dm_threads: allThreads });
        return res.status(200).json({ ok: true, messages: allThreads[key] });
      }

      if (action === 'dm_delete') {
        const friendId = Number(payload?.friend_tg_id || 0);
        const delId = String(payload?.id || '').trim();
        if (!Number.isFinite(friendId) || friendId <= 0 || !delId) {
          return res.status(400).json({ ok: false, error: 'Некорректные параметры' });
        }
        const sys = await getSystemRow(supabase);
        const allThreads = (sys.tp?.dm_threads && typeof sys.tp.dm_threads === 'object') ? { ...sys.tp.dm_threads } : {};
        const key = dmThreadKey(tgId, friendId);
        const prev = Array.isArray(allThreads[key]) ? allThreads[key] : [];
        allThreads[key] = prev.filter(m => !(m && m.id === delId && (Number(m.sender_tg_id) === tgId || isAdmin)));
        await saveSystemRow(supabase, null, { dm_threads: allThreads });
        return res.status(200).json({ ok: true, messages: allThreads[key] });
      }

      if (action === 'create_link_token') {
        const linkToken = signAccountLinkToken(tgId);
        return res.status(200).json({ ok: true, link_token: linkToken, expires_in: 600 });
      }

      if (action === 'link_telegram_code') {
        if (tgId < 900000000000) {
          return res.status(400).json({ ok: false, error: 'Telegram уже является основным способом входа для этого KODA ID' });
        }
        const code = String(payload?.code || '').replace(/\D+/g, '').trim();
        if (code.length !== 6) {
          return res.status(400).json({ ok: false, error: 'Введите 6-значный код из бота @koda_music_app_bot' });
        }
        const sys = await getSystemRow(supabase);
        const now = Date.now();
        const rl = (sys.tp && typeof sys.tp.login_code_rl === 'object' && sys.tp.login_code_rl) ? sys.tp.login_code_rl : { fails: 0, reset_at: 0 };
        const rlActive = Number(rl.reset_at || 0) > now;
        if (rlActive && Number(rl.fails || 0) >= 10) {
          return res.status(429).json({ ok: false, error: 'Слишком много неверных попыток. Повторите через 5 минут.' });
        }
        const prevCodes = (sys.tp && typeof sys.tp.login_codes === 'object' && sys.tp.login_codes) ? { ...sys.tp.login_codes } : {};
        const entry = prevCodes[code];
        if (!entry || !entry.user || !entry.user.id || Number(entry.exp || 0) < now) {
          const nextRl = rlActive
            ? { fails: Number(rl.fails || 0) + 1, reset_at: Number(rl.reset_at) }
            : { fails: 1, reset_at: now + 5 * 60 * 1000 };
          await saveSystemRow(supabase, null, { login_code_rl: nextRl });
          return res.status(400).json({ ok: false, error: 'Код неверный или устарел. Получите новый командой /login в боте.' });
        }
        delete prevCodes[code];
        const cleanCodes = {};
        for (const [k, v] of Object.entries(prevCodes)) {
          if (v && Number(v.exp || 0) > now) cleanCodes[k] = v;
        }

        const realTgId = Number(entry.user.id);
        const prevLinks = (sys.tp && typeof sys.tp.linked_accounts === 'object' && sys.tp.linked_accounts)
          ? { ...sys.tp.linked_accounts }
          : {};
        prevLinks[String(tgId)] = realTgId;
        await saveSystemRow(supabase, null, {
          login_codes: cleanCodes,
          login_code_rl: { fails: 0, reset_at: 0 },
          linked_accounts: prevLinks
        });

        await mergeSecondaryAccountIntoPrimary(supabase, tgId, realTgId, entry.user);

        const { data: priRow } = await supabase
          .from('koda_users')
          .select('display_name, username, avatar_url')
          .eq('tg_id', realTgId)
          .maybeSingle();
        const u = entry.user;
        const mergedUser = {
          id: realTgId,
          first_name: priRow?.display_name || u.first_name || 'KODA Listener',
          last_name: priRow?.display_name ? '' : (u.last_name || ''),
          username: String(priRow?.username || u.username || '').replace(/^@+/, ''),
          photo_url: priRow?.avatar_url || u.photo_url || ''
        };
        const sessionToken = signAppSessionToken(mergedUser);
        return res.status(200).json({ ok: true, session_token: sessionToken, user: mergedUser });
      }

      if (action === 'save_profile') {
        const p = payload || {};
        const { display_name, username, bio, avatar_url, banner_theme, banner_url } = p;
        const cleanUname = String(username || '').trim().slice(0, 64);
        const normUname = cleanUname ? (cleanUname.startsWith('@') ? cleanUname : '@' + cleanUname) : '';

        const { data: existingUser } = await supabase
          .from('koda_users')
          .select('taste_profile')
          .eq('tg_id', tgId)
          .maybeSingle();
        const prevTp = (existingUser?.taste_profile && typeof existingUser.taste_profile === 'object') ? existingUser.taste_profile : {};
        const prevCustom = (prevTp.profile_custom && typeof prevTp.profile_custom === 'object') ? prevTp.profile_custom : {};
        const nextCustom = { ...prevCustom, ...sanitizeProfileCustom(p) };

        await supabase.from('koda_users').update({
          display_name: String(display_name || '').trim().slice(0, 64),
          username: normUname,
          bio: String(bio || '').slice(0, 320),
          avatar_url: sanitizeMediaOrImageUrl(avatar_url, 380000),
          banner_theme: String(banner_theme || 'obsidian').slice(0, 40),
          banner_url: sanitizeMediaOrImageUrl(banner_url, 420000),
          taste_profile: { ...prevTp, profile_custom: nextCustom },
          updated_at: new Date().toISOString()
        }).eq('tg_id', tgId);
        return res.status(200).json({ ok: true });
      }

      if (action === 'save_settings') {
        const { data: existingUser } = await supabase
          .from('koda_users')
          .select('taste_profile')
          .eq('tg_id', tgId)
          .maybeSingle();
        const nextSettings = sanitizeClientSettings(payload?.settings);
        const safeTastePatch = sanitizeClientTastePatch(payload?.taste_profile);
        const mergedTaste = {
          ...(existingUser?.taste_profile || {}),
          ...safeTastePatch
        };
        if (isNowPlayingHidden(nextSettings)) {
          mergedTaste.now_playing = null;
        }
        await supabase.from('koda_users')
          .update({
            settings: nextSettings,
            taste_profile: mergedTaste,
            updated_at: new Date().toISOString()
          })
          .eq('tg_id', tgId);
        return res.status(200).json({ ok: true });
      }

      if (action === 'sync_all') {
        const { data: existingUser } = await supabase
          .from('koda_users')
          .select('*')
          .eq('tg_id', tgId)
          .maybeSingle();

        const p = payload?.profile || {};
        const incomingSettings = sanitizeClientSettings(payload?.settings);
        const incomingLikes = Array.isArray(payload?.likes) ? payload.likes.filter(t => t && t.title).slice(0, 2000) : [];
        const incomingPlaylists = Array.isArray(payload?.playlists) ? payload.playlists.filter(pl => pl && pl.id).slice(0, 40) : [];
        const incomingFavArtists = Array.isArray(payload?.favorite_artists) ? payload.favorite_artists.slice(0, 80) : [];
        const incomingSavedIds = Array.isArray(payload?.saved_playlist_ids) ? payload.saved_playlist_ids.slice(0, 60) : [];

        // Fast bulk upsert likes into koda_likes (200 rows per query -> 2000 likes in <0.5s)
        if (incomingLikes.length) {
          await bulkUpsertLikes(supabase, tgId, incomingLikes);
        }

        // Upsert playlists into koda_playlists
        await Promise.all(incomingPlaylists.map(pl => safeUpsertPlaylist(supabase, tgId, pl)));

        // Merge taste_profile + keep compact mirror backup inside koda_users so friend profiles ALWAYS show live data
        const prevTp = existingUser?.taste_profile || {};
        const mergedFavs = incomingFavArtists.length ? incomingFavArtists : (Array.isArray(prevTp.favorite_artists) ? prevTp.favorite_artists : []);
        const mergedSavedIds = incomingSavedIds.length ? incomingSavedIds : (Array.isArray(prevTp.saved_playlist_ids) ? prevTp.saved_playlist_ids : []);
        const mergedSettings = { ...(existingUser?.settings || {}), ...incomingSettings };
        const likesMirror = incomingLikes.map(compactTrackForMirror).filter(Boolean).slice(0, 120);
        const playlistsMirror = incomingPlaylists.map(compactPlaylistForMirror).filter(Boolean).slice(0, 20);

        const safeTastePatch = sanitizeClientTastePatch(payload?.taste_profile);
        const prevCustom = (prevTp.profile_custom && typeof prevTp.profile_custom === 'object') ? prevTp.profile_custom : {};
        const incomingCustom = sanitizeProfileCustom(p);
        const nextTp = {
          ...prevTp,
          ...safeTastePatch,
          ...(Object.keys(prevCustom).length || Object.keys(incomingCustom).length
            ? { profile_custom: { ...prevCustom, ...incomingCustom } }
            : {}),
          favorite_artists: mergedFavs,
          saved_playlist_ids: mergedSavedIds,
          likes_mirror: likesMirror,
          playlists_mirror: playlistsMirror
        };
        if (isNowPlayingHidden(mergedSettings)) {
          nextTp.now_playing = null;
        } else if (payload?.now_playing && payload.now_playing.title) {
          nextTp.now_playing = {
            title: String(payload.now_playing.title || '').slice(0, 120),
            artist: String(payload.now_playing.artist || '').slice(0, 120),
            cover: String(payload.now_playing.cover || '').slice(0, 500),
            track_key: String(payload.now_playing.track_key || '').slice(0, 160),
            duration: Number(payload.now_playing.duration || 0),
            is_playing: Boolean(payload.now_playing.is_playing),
            updated_at: Date.now()
          };
        }

        const cleanUname = String(p.username || existingUser?.username || (tgUser.username ? `@${tgUser.username}` : '')).trim();
        const normUname = cleanUname ? (cleanUname.startsWith('@') ? cleanUname : '@' + cleanUname) : '';
        const dispName = String(p.display_name || existingUser?.display_name || [tgUser.first_name, tgUser.last_name].filter(Boolean).join(' ') || 'User').trim();

        await supabase.from('koda_users').update({
          display_name: dispName,
          username: normUname,
          bio: p.bio !== undefined ? String(p.bio || '') : (existingUser?.bio || ''),
          avatar_url: (p.avatar_url !== undefined ? sanitizeMediaOrImageUrl(p.avatar_url, 380000) : existingUser?.avatar_url) || sanitizeSafeUrl(tgUser.photo_url) || '',
          banner_theme: String(p.banner_theme || existingUser?.banner_theme || 'obsidian').slice(0, 40),
          banner_url: p.banner_url !== undefined ? sanitizeMediaOrImageUrl(p.banner_url, 420000) : (existingUser?.banner_url || ''),
          settings: mergedSettings,
          taste_profile: nextTp,
          updated_at: new Date().toISOString()
        }).eq('tg_id', tgId);

        return res.status(200).json({ ok: true, synced_likes: incomingLikes.length, synced_playlists: incomingPlaylists.length });
      }

      if (action === 'toggle_like') {
        const { track_key, track_data, liked } = payload || {};
        if (!track_key) return res.status(400).json({ error: 'Missing track_key' });
        if (liked) {
          await safeUpsertLike(supabase, tgId, track_key, track_data);
        } else {
          await supabase.from('koda_likes').delete().eq('tg_id', tgId).eq('track_key', track_key);
        }
        // Keep likes_mirror inside koda_users immediately in sync
        const { data: uRow } = await supabase.from('koda_users').select('taste_profile').eq('tg_id', tgId).maybeSingle();
        const tp = uRow?.taste_profile || {};
        let lm = Array.isArray(tp.likes_mirror) ? tp.likes_mirror : [];
        const normKey = t => String(((t?.artist || '') + '__' + (t?.title || '')).toLowerCase().replace(/[^a-zа-яё0-9_]/gi, ''));
        if (liked && track_data) {
          const compact = compactTrackForMirror(track_data);
          if (compact) lm = [compact, ...lm.filter(x => normKey(x) !== normKey(compact))].slice(0, 120);
        } else {
          lm = lm.filter(x => normKey(x) !== String(track_key).toLowerCase().replace(/[^a-zа-яё0-9_]/gi, ''));
        }
        await supabase.from('koda_users').update({
          taste_profile: { ...tp, likes_mirror: lm },
          updated_at: new Date().toISOString()
        }).eq('tg_id', tgId);
        return res.status(200).json({ ok: true });
      }

      if (action === 'bulk_add_likes') {
        const incoming = Array.isArray(payload?.tracks) ? payload.tracks.filter(t => t && t.title).slice(0, 500) : [];
        const count = await bulkUpsertLikes(supabase, tgId, incoming);
        if (incoming.length && payload?.update_mirror !== false) {
          const { data: uRow } = await supabase.from('koda_users').select('taste_profile').eq('tg_id', tgId).maybeSingle();
          const tp = uRow?.taste_profile || {};
          const prevLm = Array.isArray(tp.likes_mirror) ? tp.likes_mirror : [];
          const normKey = t => String(((t?.artist || '') + '__' + (t?.title || '')).toLowerCase().replace(/[^a-zа-яё0-9_]/gi, ''));
          const seen = new Set();
          const merged = [];
          for (const item of [...incoming.map(compactTrackForMirror).filter(Boolean), ...prevLm]) {
            const k = normKey(item);
            if (!seen.has(k)) { seen.add(k); merged.push(item); }
            if (merged.length >= 120) break;
          }
          await supabase.from('koda_users').update({
            taste_profile: { ...tp, likes_mirror: merged },
            updated_at: new Date().toISOString()
          }).eq('tg_id', tgId);
        }
        return res.status(200).json({ ok: true, count });
      }

      if (action === 'save_playlist') {
        const plId = await safeUpsertPlaylist(supabase, tgId, payload || {});
        // Keep playlists_mirror inside koda_users immediately in sync
        const { data: uRow } = await supabase.from('koda_users').select('taste_profile').eq('tg_id', tgId).maybeSingle();
        const tp = uRow?.taste_profile || {};
        let pm = Array.isArray(tp.playlists_mirror) ? tp.playlists_mirror : [];
        const compact = compactPlaylistForMirror({ ...(payload || {}), id: plId });
        if (compact) pm = [compact, ...pm.filter(x => x && x.id !== plId)].slice(0, 20);
        await supabase.from('koda_users').update({
          taste_profile: { ...tp, playlists_mirror: pm },
          updated_at: new Date().toISOString()
        }).eq('tg_id', tgId);
        return res.status(200).json({ ok: true, id: plId });
      }

      if (action === 'delete_playlist') {
        const delId = String(payload?.id || '');
        await supabase.from('koda_playlists').delete().eq('id', delId).eq('tg_id', tgId);
        const { data: uRow } = await supabase.from('koda_users').select('taste_profile').eq('tg_id', tgId).maybeSingle();
        const tp = uRow?.taste_profile || {};
        const pm = (Array.isArray(tp.playlists_mirror) ? tp.playlists_mirror : []).filter(x => x && x.id !== delId);
        await supabase.from('koda_users').update({
          taste_profile: { ...tp, playlists_mirror: pm },
          updated_at: new Date().toISOString()
        }).eq('tg_id', tgId);
        return res.status(200).json({ ok: true });
      }

      if (action === 'toggle_saved_playlist') {
        const { playlist_id, saved } = payload || {};
        if (!playlist_id) return res.status(400).json({ error: 'Missing playlist_id' });
        const { data: userRow } = await supabase
          .from('koda_users')
          .select('taste_profile')
          .eq('tg_id', tgId)
          .maybeSingle();
        const tp = userRow?.taste_profile || {};
        let ids = Array.isArray(tp.saved_playlist_ids) ? [...tp.saved_playlist_ids] : [];
        if (saved) {
          ids = [playlist_id, ...ids.filter(x => x !== playlist_id)].slice(0, 60);
        } else {
          ids = ids.filter(x => x !== playlist_id);
        }
        await supabase.from('koda_users')
          .update({
            taste_profile: { ...tp, saved_playlist_ids: ids },
            updated_at: new Date().toISOString()
          })
          .eq('tg_id', tgId);
        return res.status(200).json({ ok: true, saved_playlist_ids: ids });
      }

      if (action === 'save_favorite_artists') {
        const list = Array.isArray(payload?.artists) ? payload.artists.slice(0, 80) : [];
        const { data: userRow } = await supabase
          .from('koda_users')
          .select('taste_profile')
          .eq('tg_id', tgId)
          .maybeSingle();
        const tp = userRow?.taste_profile || {};
        await supabase.from('koda_users')
          .update({
            taste_profile: { ...tp, favorite_artists: list },
            updated_at: new Date().toISOString()
          })
          .eq('tg_id', tgId);
        return res.status(200).json({ ok: true });
      }

      if (action === 'update_now_playing') {
        const { data: userRow } = await supabase
          .from('koda_users')
          .select('settings, taste_profile')
          .eq('tg_id', tgId)
          .maybeSingle();
        const tp = userRow?.taste_profile || {};
        const st = userRow?.settings || {};
        const np = (!isNowPlayingHidden(st) && payload && payload.title) ? {
          title: String(payload.title || '').slice(0, 120),
          artist: String(payload.artist || '').slice(0, 120),
          cover: String(payload.cover || '').slice(0, 500),
          track_key: String(payload.track_key || '').slice(0, 160),
          duration: Number(payload.duration || 0),
          is_playing: Boolean(payload.is_playing),
          updated_at: Date.now()
        } : null;
        await supabase.from('koda_users')
          .update({
            taste_profile: { ...tp, now_playing: np },
            updated_at: new Date().toISOString()
          })
          .eq('tg_id', tgId);
        return res.status(200).json({ ok: true });
      }

      if (action === 'toggle_friend') {
        const friendTgId = Number(payload?.friend_tg_id);
        if (!Number.isFinite(friendTgId) || friendTgId <= 0 || friendTgId === tgId) {
          return res.status(400).json({ error: 'Invalid friend_tg_id' });
        }
        const [{ data: myRow }, { data: targetRow }] = await Promise.all([
          supabase.from('koda_users').select('display_name, username, avatar_url, taste_profile').eq('tg_id', tgId).maybeSingle(),
          supabase.from('koda_users').select('display_name, username, avatar_url, taste_profile').eq('tg_id', friendTgId).maybeSingle()
        ]);
        if (!targetRow) return res.status(404).json({ error: 'Пользователь не найден' });

        const myTp = myRow?.taste_profile || {};
        const targetTp = targetRow?.taste_profile || {};
        let myIds = Array.isArray(myTp.friend_ids) ? myTp.friend_ids.map(Number) : [];
        let targetIds = Array.isArray(targetTp.friend_ids) ? targetTp.friend_ids.map(Number) : [];
        let myIncoming = Array.isArray(myTp.incoming_friend_requests) ? [...myTp.incoming_friend_requests] : [];
        let myOutgoing = Array.isArray(myTp.outgoing_friend_requests) ? myTp.outgoing_friend_requests.map(Number) : [];
        let targetIncoming = Array.isArray(targetTp.incoming_friend_requests) ? [...targetTp.incoming_friend_requests] : [];
        let targetOutgoing = Array.isArray(targetTp.outgoing_friend_requests) ? targetTp.outgoing_friend_requests.map(Number) : [];
        let targetNotifs = Array.isArray(targetTp.notifications) ? [...targetTp.notifications] : [];

        const myName = myRow?.display_name || [tgUser.first_name, tgUser.last_name].filter(Boolean).join(' ') || 'Слушатель KODA';
        const myAvatar = myRow?.avatar_url || tgUser.photo_url || '';
        const alreadyFriend = myIds.includes(friendTgId);
        const wantAdd = payload?.add !== undefined ? Boolean(payload.add) : !alreadyFriend;
        let status = 'removed';

        if (!wantAdd) {
          // Remove friendship or cancel outgoing request (+ clean up pending request notification)
          myIds = myIds.filter(x => x !== friendTgId);
          targetIds = targetIds.filter(x => x !== tgId);
          myOutgoing = myOutgoing.filter(x => x !== friendTgId);
          targetIncoming = targetIncoming.filter(r => Number(typeof r === 'object' ? r?.tg_id : r) !== tgId);
          targetNotifs = targetNotifs.filter(n => !(n && n.type === 'friend_request' && Number(n.from_tg_id) === tgId));
          status = 'removed';
        } else if (myIncoming.some(r => Number(typeof r === 'object' ? r?.tg_id : r) === friendTgId)) {
          // Mutual request! Immediately accept & make both friends
          myIncoming = myIncoming.filter(r => Number(typeof r === 'object' ? r?.tg_id : r) !== friendTgId);
          myOutgoing = myOutgoing.filter(x => x !== friendTgId);
          targetOutgoing = targetOutgoing.filter(x => x !== tgId);
          targetIncoming = targetIncoming.filter(r => Number(typeof r === 'object' ? r?.tg_id : r) !== tgId);
          myIds = [friendTgId, ...myIds.filter(x => x !== friendTgId)].slice(0, 100);
          targetIds = [tgId, ...targetIds.filter(x => x !== tgId)].slice(0, 100);
          targetNotifs = [{
            id: `nf_${Date.now()}_${crypto.randomBytes(2).toString('hex')}`,
            type: 'friend_accepted',
            from_tg_id: tgId,
            from_name: String(myName).slice(0, 48),
            from_avatar: String(myAvatar).slice(0, 400),
            text: `${myName} принял(а) вашу заявку в друзья`,
            read: false,
            created_at: Date.now()
          }, ...targetNotifs].slice(0, 40);
          status = 'friends';
        } else if (!alreadyFriend) {
          // Send new friend request!
          if (!myOutgoing.includes(friendTgId)) myOutgoing = [friendTgId, ...myOutgoing].slice(0, 60);
          if (!targetIncoming.some(r => Number(typeof r === 'object' ? r?.tg_id : r) === tgId)) {
            targetIncoming = [{ tg_id: tgId, created_at: Date.now() }, ...targetIncoming].slice(0, 60);
          }
          targetNotifs = [{
            id: `nf_${Date.now()}_${crypto.randomBytes(2).toString('hex')}`,
            type: 'friend_request',
            from_tg_id: tgId,
            from_name: String(myName).slice(0, 48),
            from_avatar: String(myAvatar).slice(0, 400),
            text: `${myName} хочет добавить вас в друзья`,
            read: false,
            created_at: Date.now()
          }, ...targetNotifs.filter(n => !(n && n.type === 'friend_request' && Number(n.from_tg_id) === tgId))].slice(0, 40);
          status = 'pending';
        } else {
          status = 'friends';
        }

        await Promise.all([
          supabase.from('koda_users').update({
            taste_profile: { ...myTp, friend_ids: myIds, incoming_friend_requests: myIncoming, outgoing_friend_requests: myOutgoing },
            updated_at: new Date().toISOString()
          }).eq('tg_id', tgId),
          supabase.from('koda_users').update({
            taste_profile: { ...targetTp, friend_ids: targetIds, incoming_friend_requests: targetIncoming, outgoing_friend_requests: targetOutgoing, notifications: targetNotifs },
            updated_at: new Date().toISOString()
          }).eq('tg_id', friendTgId)
        ]);

        const [friends, incUsers] = await Promise.all([
          fetchFriendsByIds(supabase, myIds),
          fetchFriendsByIds(supabase, myIncoming.map(r => Number(typeof r === 'object' ? r?.tg_id : r)))
        ]);
        return res.status(200).json({
          ok: true,
          status,
          is_friend: status === 'friends',
          friends,
          outgoing_friend_requests: myOutgoing,
          incoming_friend_requests: incUsers.map(u => ({ ...u, created_at: Date.now() }))
        });
      }

      if (action === 'respond_friend_request') {
        const reqTgId = Number(payload?.requester_tg_id || 0);
        const accept = payload?.decision === 'accept';
        if (!Number.isFinite(reqTgId) || reqTgId <= 0 || reqTgId === tgId) {
          return res.status(400).json({ ok: false, error: 'Некорректная заявка' });
        }
        const [{ data: myRow }, { data: reqRow }] = await Promise.all([
          supabase.from('koda_users').select('display_name, avatar_url, taste_profile').eq('tg_id', tgId).maybeSingle(),
          supabase.from('koda_users').select('display_name, avatar_url, taste_profile').eq('tg_id', reqTgId).maybeSingle()
        ]);
        const myTp = myRow?.taste_profile || {};
        const reqTp = reqRow?.taste_profile || {};
        let myIds = Array.isArray(myTp.friend_ids) ? myTp.friend_ids.map(Number) : [];
        let reqIds = Array.isArray(reqTp.friend_ids) ? reqTp.friend_ids.map(Number) : [];
        const myIncoming = (Array.isArray(myTp.incoming_friend_requests) ? myTp.incoming_friend_requests : [])
          .filter(r => Number(typeof r === 'object' ? r?.tg_id : r) !== reqTgId);
        const reqOutgoing = (Array.isArray(reqTp.outgoing_friend_requests) ? reqTp.outgoing_friend_requests.map(Number) : [])
          .filter(x => x !== tgId);
        const myNotifs = (Array.isArray(myTp.notifications) ? myTp.notifications : [])
          .filter(n => !(n && n.type === 'friend_request' && Number(n.from_tg_id) === reqTgId));
        let reqNotifs = Array.isArray(reqTp.notifications) ? [...reqTp.notifications] : [];

        if (accept) {
          const myName = myRow?.display_name || [tgUser.first_name, tgUser.last_name].filter(Boolean).join(' ') || 'Слушатель KODA';
          const myAvatar = myRow?.avatar_url || tgUser.photo_url || '';
          myIds = [reqTgId, ...myIds.filter(x => x !== reqTgId)].slice(0, 100);
          reqIds = [tgId, ...reqIds.filter(x => x !== tgId)].slice(0, 100);
          reqNotifs = [{
            id: `nf_${Date.now()}_${crypto.randomBytes(2).toString('hex')}`,
            type: 'friend_accepted',
            from_tg_id: tgId,
            from_name: String(myName).slice(0, 48),
            from_avatar: String(myAvatar).slice(0, 400),
            text: `${myName} принял(а) вашу заявку в друзья`,
            read: false,
            created_at: Date.now()
          }, ...reqNotifs].slice(0, 40);
        }

        await Promise.all([
          supabase.from('koda_users').update({
            taste_profile: { ...myTp, friend_ids: myIds, incoming_friend_requests: myIncoming, notifications: myNotifs },
            updated_at: new Date().toISOString()
          }).eq('tg_id', tgId),
          reqRow ? supabase.from('koda_users').update({
            taste_profile: { ...reqTp, friend_ids: reqIds, outgoing_friend_requests: reqOutgoing, notifications: reqNotifs },
            updated_at: new Date().toISOString()
          }).eq('tg_id', reqTgId) : Promise.resolve()
        ]);

        const [friends, incUsers] = await Promise.all([
          fetchFriendsByIds(supabase, myIds),
          fetchFriendsByIds(supabase, myIncoming.map(r => Number(typeof r === 'object' ? r?.tg_id : r)))
        ]);
        return res.status(200).json({
          ok: true,
          accepted: accept,
          friends,
          incoming_friend_requests: incUsers.map(u => ({ ...u, created_at: Date.now() })),
          notifications: myNotifs
        });
      }

      if (action === 'notifications_read') {
        const { data: myRow } = await supabase.from('koda_users').select('taste_profile').eq('tg_id', tgId).maybeSingle();
        const myTp = myRow?.taste_profile || {};
        const nextNotifs = (Array.isArray(myTp.notifications) ? myTp.notifications : []).map(n => (n ? { ...n, read: true } : n));
        await supabase.from('koda_users').update({
          taste_profile: { ...myTp, notifications: nextNotifs },
          updated_at: new Date().toISOString()
        }).eq('tg_id', tgId);
        return res.status(200).json({ ok: true, notifications: nextNotifs });
      }

      /* ==================== KODA FOR ARTISTS: VERIFICATION & TRACK UPLOAD ==================== */
      if (action === 'apply_artist_verification') {
        const stageName = String(payload?.stage_name || '').trim().slice(0, 64);
        const genre = String(payload?.genre || 'Хип-хоп').trim().slice(0, 40);
        const socialLink = String(payload?.social_link || '').trim().slice(0, 240);
        const proofNote = String(payload?.proof_note || '').trim().slice(0, 320);
        const agreed = Boolean(payload?.agreed_rights);

        if (stageName.length < 2) {
          return res.status(400).json({ error: 'Укажите сценическое имя (минимум 2 символа)' });
        }
        if (socialLink.length < 4) {
          return res.status(400).json({ error: 'Укажите ссылку на ваш канал, соцсеть или карточку артиста' });
        }
        if (!agreed) {
          return res.status(400).json({ error: 'Необходимо подтвердить права и правила безопасности' });
        }

        const { data: userRow } = await supabase
          .from('koda_users')
          .select('taste_profile')
          .eq('tg_id', tgId)
          .maybeSingle();
        const tp = userRow?.taste_profile || {};
        const verification = {
          status: isAdmin ? 'approved' : 'pending',
          stage_name: stageName,
          genre,
          social_link: socialLink,
          proof_note: proofNote,
          contact: tgUser.username ? `@${tgUser.username}` : `tg:${tgId}`,
          applied_at: Date.now(),
          reviewed_at: isAdmin ? Date.now() : null,
          reject_reason: ''
        };
        await supabase.from('koda_users')
          .update({
            taste_profile: { ...tp, artist_verification: verification },
            updated_at: new Date().toISOString()
          })
          .eq('tg_id', tgId);

        return res.status(200).json({ ok: true, artist_verification: verification });
      }

      if (action === 'create_upload_url') {
        const { data: userRow } = await supabase
          .from('koda_users')
          .select('taste_profile')
          .eq('tg_id', tgId)
          .maybeSingle();
        const av = userRow?.taste_profile?.artist_verification;
        if (!isAdmin && (!av || av.status !== 'approved')) {
          return res.status(403).json({ error: 'Сначала пройдите верификацию артиста' });
        }

        const kind = payload?.kind === 'cover' ? 'cover' : 'audio';
        const rawExt = String(payload?.ext || '').toLowerCase().replace(/[^a-z0-9]/g, '');
        const allowedAudio = ['mp3', 'm4a', 'mp4', 'aac', 'wav'];
        const allowedCover = ['jpg', 'jpeg', 'png', 'webp'];
        const ext = kind === 'cover'
          ? (allowedCover.includes(rawExt) ? rawExt : 'jpg')
          : (allowedAudio.includes(rawExt) ? rawExt : 'mp3');

        const bucket = await ensureAudioBucket(supabase);
        const rand = crypto.randomBytes(4).toString('hex');
        const storagePath = `artist_uploads/${kind}/${tgId}_${Date.now()}_${rand}.${ext}`;

        const { data: signedData, error: signErr } = await supabase.storage
          .from(bucket)
          .createSignedUploadUrl(storagePath);

        if (signErr || !signedData?.signedUrl) {
          console.error('[koda_library] create_upload_url error:', signErr?.message);
          return res.status(500).json({ error: 'Не удалось создать ссылку загрузки' });
        }

        const supabaseUrl = (process.env.SUPABASE_URL || '').replace(/\/$/, '');
        const publicUrl = `${supabaseUrl}/storage/v1/object/public/${bucket}/${storagePath}`;
        return res.status(200).json({
          ok: true,
          signed_url: signedData.signedUrl,
          public_url: publicUrl,
          path: storagePath
        });
      }

      if (action === 'submit_artist_track') {
        const { data: userRow } = await supabase
          .from('koda_users')
          .select('display_name, taste_profile')
          .eq('tg_id', tgId)
          .maybeSingle();
        const av = userRow?.taste_profile?.artist_verification;
        if (!isAdmin && (!av || av.status !== 'approved')) {
          return res.status(403).json({ error: 'Сначала пройдите верификацию артиста' });
        }

        const title = String(payload?.title || '').trim().slice(0, 100);
        const artist = String(payload?.artist || av?.stage_name || userRow?.display_name || 'Артист KODA').trim().slice(0, 80);
        const feat = String(payload?.feat || '').trim().slice(0, 80);
        const genre = String(payload?.genre || av?.genre || 'Хип-хоп').trim().slice(0, 40);
        const audioUrl = sanitizeSafeUrl(payload?.audio_url, 600);
        const coverUrl = sanitizeSafeUrl(payload?.cover_url, 600);
        const duration = Math.max(15, Math.min(900, Math.round(Number(payload?.duration || 180))));

        if (!title || !audioUrl.startsWith('http')) {
          return res.status(400).json({ error: 'Укажите название трека и загрузите аудиофайл' });
        }

        const sys = await getSystemRow(supabase);
        const autoApprove = isAdmin || Boolean(sys.settings.auto_approve_tracks);
        const newRelease = {
          id: `kr_${tgId}_${Date.now()}`,
          tg_id: tgId,
          artist,
          feat,
          title,
          genre,
          duration,
          audio_url: audioUrl,
          cover_url: coverUrl,
          status: autoApprove ? 'approved' : 'pending',
          reject_reason: '',
          created_at: Date.now(),
          reviewed_at: autoApprove ? Date.now() : null
        };

        const nextReleases = [newRelease, ...sys.releases].slice(0, 300);
        await saveSystemRow(supabase, null, { releases: nextReleases });

        return res.status(200).json({
          ok: true,
          release: formatPublicRelease(newRelease),
          my_releases: nextReleases.filter(r => Number(r.tg_id) === tgId).map(formatPublicRelease)
        });
      }

      if (action === 'delete_my_artist_track') {
        const trackId = String(payload?.track_id || '').trim();
        if (!trackId) return res.status(400).json({ error: 'Missing track_id' });
        const sys = await getSystemRow(supabase);
        const target = sys.releases.find(r => r && r.id === trackId);
        if (!target) return res.status(404).json({ error: 'Трек не найден' });
        if (!isAdmin && Number(target.tg_id) !== tgId) {
          return res.status(403).json({ error: 'Нет прав на удаление этого трека' });
        }
        const nextReleases = sys.releases.filter(r => r && r.id !== trackId);
        await saveSystemRow(supabase, null, { releases: nextReleases });
        return res.status(200).json({
          ok: true,
          my_releases: nextReleases.filter(r => Number(r.tg_id) === tgId).map(formatPublicRelease)
        });
      }

      /* ==================== ADMIN ACTIONS (MAINTENANCE + MODERATION) ==================== */
      if (action === 'admin_set_maintenance') {
        if (!isAdmin) return res.status(403).json({ error: 'Только для администратора' });
        const patch = {
          maintenance: Boolean(payload?.maintenance),
          maintenance_title: String(payload?.title || DEFAULT_SYSTEM_SETTINGS.maintenance_title).trim().slice(0, 80),
          maintenance_message: String(payload?.message || DEFAULT_SYSTEM_SETTINGS.maintenance_message).trim().slice(0, 320),
          maintenance_eta: String(payload?.eta || '').trim().slice(0, 80),
          auto_approve_tracks: Boolean(payload?.auto_approve_tracks)
        };
        const savedSys = await saveSystemRow(supabase, patch, null);
        return res.status(200).json({ ok: true, system_config: savedSys.settings });
      }

      if (action === 'admin_review_artist') {
        if (!isAdmin) return res.status(403).json({ error: 'Только для администратора' });
        const targetId = Number(payload?.target_tg_id);
        const decision = payload?.decision === 'approved' ? 'approved' : 'rejected';
        const reason = String(payload?.reason || '').trim().slice(0, 200);
        if (!Number.isFinite(targetId) || targetId <= 0) {
          return res.status(400).json({ error: 'Invalid target_tg_id' });
        }
        const { data: uRow } = await supabase
          .from('koda_users')
          .select('taste_profile')
          .eq('tg_id', targetId)
          .maybeSingle();
        if (!uRow) return res.status(404).json({ error: 'Пользователь не найден' });
        const tp = uRow.taste_profile || {};
        const prev = tp.artist_verification || { stage_name: 'Артист' };
        const updatedAv = {
          ...prev,
          status: decision,
          reviewed_at: Date.now(),
          reject_reason: decision === 'rejected' ? (reason || 'Недостаточно данных для подтверждения авторства') : ''
        };
        await supabase.from('koda_users')
          .update({
            taste_profile: { ...tp, artist_verification: updatedAv },
            updated_at: new Date().toISOString()
          })
          .eq('tg_id', targetId);
        return res.status(200).json({ ok: true, artist_verification: updatedAv });
      }

      if (action === 'admin_review_track') {
        if (!isAdmin) return res.status(403).json({ error: 'Только для администратора' });
        const trackId = String(payload?.track_id || '').trim();
        const decision = String(payload?.decision || '').trim();
        const reason = String(payload?.reason || '').trim().slice(0, 200);
        const sys = await getSystemRow(supabase);

        let nextReleases;
        if (decision === 'delete') {
          nextReleases = sys.releases.filter(r => r && r.id !== trackId);
        } else {
          const newStatus = decision === 'approved' ? 'approved' : 'rejected';
          nextReleases = sys.releases.map(r => {
            if (!r || r.id !== trackId) return r;
            return {
              ...r,
              status: newStatus,
              reviewed_at: Date.now(),
              reject_reason: newStatus === 'rejected' ? (reason || 'Не прошёл проверку модерации') : ''
            };
          });
        }
        await saveSystemRow(supabase, null, { releases: nextReleases });
        return res.status(200).json({ ok: true, releases: nextReleases.map(formatPublicRelease) });
      }

      return res.status(400).json({ error: 'Unknown action' });
    }

    return res.status(405).json({ error: 'Method not allowed' });
  } catch (err) {
    if (err && err.statusCode === 403) {
      return res.status(403).json({ error: 'Нет прав на изменение чужих данных' });
    }
    console.error('[koda_library] unhandled error:', err?.message || err);
    return res.status(500).json({ error: 'Внутренняя ошибка сервера' });
  }
}
