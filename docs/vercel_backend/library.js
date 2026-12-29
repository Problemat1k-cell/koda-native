// KODA Library API v2.0 (Telegram Mini App + Standalone App Session Tokens & /login 6-Digit Sync)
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
      const artistVerification = tasteProfile.artist_verification || null;

      const myReleases = sys.releases
        .filter(r => r && Number(r.tg_id) === tgId)
        .map(formatPublicRelease);
      const approvedReleases = sys.releases
        .filter(r => r && r.status === 'approved' && r.audio_url)
        .map(formatPublicRelease)
        .slice(0, 60);

      const [savedPlaylists, friends] = await Promise.all([
        (async () => {
          if (!savedIds.length) return [];
          const { data: savedRows } = await supabase.from('koda_playlists').select('*').in('id', savedIds);
          const enriched = await attachAuthorsToPlaylists(supabase, savedRows || [], false);
          const byId = Object.fromEntries(enriched.map(p => [p.id, p]));
          return savedIds.map(id => byId[id]).filter(Boolean);
        })(),
        fetchFriendsByIds(supabase, friendIds)
      ]);

      return res.status(200).json({
        is_admin: isAdmin,
        system: {
          maintenance: Boolean(sys.settings.maintenance),
          title: sys.settings.maintenance_title,
          message: sys.settings.maintenance_message,
          eta: sys.settings.maintenance_eta,
          auto_approve_tracks: Boolean(sys.settings.auto_approve_tracks)
        },
        profile: userRes.data || {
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
        friends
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

      if (action === 'save_profile') {
        const { display_name, username, bio, avatar_url, banner_theme, banner_url } = payload || {};
        const cleanUname = String(username || '').trim().slice(0, 64);
        const normUname = cleanUname ? (cleanUname.startsWith('@') ? cleanUname : '@' + cleanUname) : '';
        await supabase.from('koda_users').update({
          display_name: String(display_name || '').trim().slice(0, 64),
          username: normUname,
          bio: String(bio || '').slice(0, 320),
          avatar_url: sanitizeSafeUrl(avatar_url),
          banner_theme: String(banner_theme || 'obsidian').slice(0, 40),
          banner_url: sanitizeSafeUrl(banner_url),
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
        const nextTp = {
          ...prevTp,
          ...safeTastePatch,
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
          avatar_url: sanitizeSafeUrl(p.avatar_url) || existingUser?.avatar_url || sanitizeSafeUrl(tgUser.photo_url) || '',
          banner_theme: String(p.banner_theme || existingUser?.banner_theme || 'obsidian').slice(0, 40),
          banner_url: p.banner_url !== undefined ? sanitizeSafeUrl(p.banner_url) : (existingUser?.banner_url || ''),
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
        const { data: userRow } = await supabase
          .from('koda_users')
          .select('taste_profile')
          .eq('tg_id', tgId)
          .maybeSingle();
        const tp = userRow?.taste_profile || {};
        let ids = Array.isArray(tp.friend_ids) ? tp.friend_ids.map(Number) : [];
        const add = payload?.add !== undefined ? Boolean(payload.add) : !ids.includes(friendTgId);
        if (add) {
          ids = [friendTgId, ...ids.filter(x => x !== friendTgId)].slice(0, 100);
        } else {
          ids = ids.filter(x => x !== friendTgId);
        }
        await supabase.from('koda_users')
          .update({
            taste_profile: { ...tp, friend_ids: ids },
            updated_at: new Date().toISOString()
          })
          .eq('tg_id', tgId);
        const friends = await fetchFriendsByIds(supabase, ids);
        return res.status(200).json({ ok: true, is_friend: add, friends });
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
