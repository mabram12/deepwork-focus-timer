"use strict";
// Deep Work for the web. Uses an absolute end time so the timer stays correct if the tab sleeps.
const THEMES = { midnight: ["Midnight", "#18163A", "#3E2C78", "#7C94FF", "#5EE6B5", "#fff"], paper: ["Paper", "#FBF8F2", "#EDE6D8", "#E2553F", "#3A8F6B", "#2B2622"],
  forest: ["Forest", "#0E2219", "#1F4A35", "#8BE08F", "#F4D35E", "#fff"], sunset: ["Sunset", "#2B1036", "#C2475A", "#FFB36B", "#9EE7FF", "#fff"],
  ocean: ["Ocean", "#05233F", "#0B6E8E", "#6FF2E8", "#FFD166", "#fff"], mono: ["Mono", "#000000", "#1C1C1E", "#FFFFFF", "#8E8E93", "#fff"], sakura: ["Sakura", "#FFF1F4", "#F7D3DE", "#D6457A", "#5A8DD6", "#3A1E2A"] };
const PRESETS = { classic: ["Classic Pomodoro", 25, 5, 15], sprint: ["Sprint", 15, 3, 10], deep: ["Deep Work", 50, 10, 30], ultradian: ["Ultradian", 90, 20, 30] };
const SOUNDS = { off: "🔇 Off", white: "🌫️ White", pink: "🌸 Pink", brown: "🟤 Brown", rain: "🌧️ Rain", ocean: "🌊 Ocean", fire: "🔥 Fireplace", binaural: "🧠 Alpha" };
const PH = { focus: "Focus", short: "Short break", long: "Long break" };
const S = Object.assign({ theme: "midnight", preset: "classic", focus: 25, short: 5, long: 15, before: 4, goal: 120, autoBreaks: false, autoFocus: false, chime: true, notify: false, sound: "off", volume: 0.6 }, K.get("settings", {}));
const saveS = () => K.set("settings", S);
let sessions = K.get("sessions", []);
const T = Object.assign({ phase: "focus", count: 0, remaining: S.focus * 60, duration: S.focus * 60, running: false, end: null, startedAt: null, intention: "" }, K.get("timer", {}));
const saveT = () => K.set("timer", T);
let tab = "timer";
const $ = document.getElementById("app");

function applyTheme() {
  const t = THEMES[S.theme], r = document.documentElement.style;
  r.setProperty("--t1", t[1]); r.setProperty("--t2", t[2]); r.setProperty("--acc", t[3]); r.setProperty("--brk", t[4]); r.setProperty("--tx", t[5]);
  r.setProperty("--pc", T.phase === "focus" ? t[3] : t[4]);
  document.body.classList.toggle("light", t[5] !== "#fff");
  document.querySelector('meta[name="theme-color"]').content = t[1];
}
const durFor = (p) => (p === "focus" ? S.focus : p === "short" ? S.short : S.long) * 60;
const fmt = (s) => { const n = Math.ceil(s); return `${String(Math.floor(n / 60)).padStart(2, "0")}:${String(n % 60).padStart(2, "0")}`; };

// ---------- timer ----------
function start() { if (T.remaining <= 0) T.remaining = T.duration; T.end = Date.now() + T.remaining * 1000; if (!T.startedAt) T.startedAt = Date.now(); T.running = true; saveT(); sound.resume(); K.buzz(8); render(); }
function pause() { if (!T.running) return; T.remaining = Math.max(0, (T.end - Date.now()) / 1000); T.running = false; T.end = null; saveT(); render(); }
function reset() { pause(); T.remaining = T.duration; T.startedAt = null; saveT(); render(); }
function skip() { pause(); advance(false); }
function tick() {
  if (T.running) {
    T.remaining = Math.max(0, (T.end - Date.now()) / 1000);
    if (T.remaining <= 0) finishPhase();
    const el = document.getElementById("tm"); if (el) el.textContent = fmt(T.remaining);
    const arc = document.getElementById("arc"); if (arc) arc.style.strokeDashoffset = 2 * Math.PI * 140 * (T.remaining / T.duration);
    document.title = `${fmt(T.remaining)} · ${PH[T.phase]}`;
  }
}
function finishPhase() {
  const end = T.end || Date.now(); T.running = false; T.end = null;
  if (T.phase === "focus") { sessions.push({ start: T.startedAt || end - T.duration * 1000, end, dur: T.duration, intention: T.intention.trim() }); K.set("sessions", sessions); }
  if (S.chime) chime();
  K.buzz([60, 80, 60]);
  if (S.notify) K.notify(T.phase === "focus" ? "Focus session done 🎉" : "Break's over", T.phase === "focus" ? "Time for a break." : "Back to it.");
  advance(true);
}
function advance(done) {
  if (T.phase === "focus") { if (done) T.count++; T.phase = T.count >= S.before ? "long" : "short"; }
  else { if (T.phase === "long") T.count = 0; T.phase = "focus"; }
  T.duration = durFor(T.phase); T.remaining = T.duration; T.startedAt = null; saveT(); applyTheme();
  if (done && (T.phase === "focus" ? S.autoFocus : S.autoBreaks)) start(); else render();
}
setInterval(tick, 250);
document.addEventListener("visibilitychange", tick);

// ---------- sound (synthesised, like SoundEngine.swift) ----------
const sound = (() => {
  let ac = null, src = null, gain = null; const cache = {};
  function make(kind) {
    const sr = ac.sampleRate, n = sr * 12, buf = ac.createBuffer(2, n, sr), L = buf.getChannelData(0), R = buf.getChannelData(1);
    let b0 = 0, b1 = 0, b2 = 0, b3 = 0, b4 = 0, b5 = 0, b6 = 0, brown = 0, brown2 = 0, lp = 0, dropEnv = 0, dropFreq = 2000, dropPan = 0.5, dropPh = 0, lfo = 0, lfo2 = 0, cr = 0, crPan = 0.5, pL = 0, pR = 0;
    const W = () => Math.random() * 2 - 1;
    const pink = (w) => { b0 = 0.99886 * b0 + w * 0.0555179; b1 = 0.99332 * b1 + w * 0.0750759; b2 = 0.969 * b2 + w * 0.153852; b3 = 0.8665 * b3 + w * 0.3104856; b4 = 0.55 * b4 + w * 0.5329522; b5 = -0.7616 * b5 - w * 0.016898; const o = (b0 + b1 + b2 + b3 + b4 + b5 + b6 + w * 0.5362) * 0.06; b6 = w * 0.115926; return o; };
    const br = (w) => { brown = (brown + 0.02 * w) / 1.02; return brown * 3.5; };
    for (let i = 0; i < n; i++) {
      const w = W(); let l = 0, r = 0;
      if (kind === "white") { l = w * 0.3; r = W() * 0.3; }
      else if (kind === "pink") { l = r = pink(w); }
      else if (kind === "brown") { l = r = br(w); }
      else if (kind === "rain") { const p = pink(w); lp += (p - lp) * 0.15; const hiss = (p - lp) * 1.4 + p * 0.25; if (Math.random() < 40 / sr) { dropEnv = 0.6 + Math.random() * 0.4; dropFreq = 1800 + Math.random() * 3200; dropPan = Math.random(); } dropEnv *= 0.9965; dropPh += 2 * Math.PI * dropFreq / sr; const d = Math.sin(dropPh) * dropEnv * 0.08; l = hiss + d * (1 - dropPan); r = hiss + d * dropPan; }
      else if (kind === "ocean") { lfo += 2 * Math.PI * (1 / 12) / sr; lfo2 += 2 * Math.PI * (2 / 12) / sr; const s1 = 0.5 + 0.5 * Math.sin(lfo), s2 = 0.5 + 0.5 * Math.sin(lfo2), sl = 0.2 + 0.8 * s1 * s1, m = 0.6 * s1 + 0.4 * s2, sR = 0.2 + 0.8 * m * m, b = br(w), p = pink(W()); lp += (p - lp) * 0.08; l = (b * 0.7 + lp * 1.2) * sl; r = (b * 0.7 + lp * 1.2) * sR; }
      else if (kind === "fire") { brown2 = (brown2 + 0.01 * w) / 1.01; const rum = brown2 * 4; if (Math.random() < 12 / sr) { cr = 0.5 + Math.random() * 0.5; crPan = Math.random(); } cr *= 0.985; const c = W() * cr * 0.5; l = rum + c * (1 - crPan); r = rum + c * crPan; }
      else if (kind === "binaural") { pL += 2 * Math.PI * 200 / sr; pR += 2 * Math.PI * 210 / sr; const bed = pink(w) * 0.15; l = Math.sin(pL) * 0.22 + bed; r = Math.sin(pR) * 0.22 + bed; }
      L[i] = Math.max(-1, Math.min(1, l)); R[i] = Math.max(-1, Math.min(1, r));
    }
    const fade = sr * 0.5; for (let i = 0; i < fade; i++) { const k = i / fade; L[i] *= k; R[i] *= k; L[n - 1 - i] *= k; R[n - 1 - i] *= k; }
    return buf;
  }
  function set(kind) {
    if (src) { const s = src, g = gain; g.gain.setTargetAtTime(0, ac.currentTime, 0.3); setTimeout(() => { try { s.stop(); } catch {} }, 1200); src = null; }
    if (kind === "off") return;
    ac = ac || new (window.AudioContext || window.webkitAudioContext)(); ac.resume();
    cache[kind] = cache[kind] || make(kind);
    src = ac.createBufferSource(); src.buffer = cache[kind]; src.loop = true; gain = ac.createGain(); gain.gain.value = 0;
    gain.gain.setTargetAtTime(S.volume, ac.currentTime, 0.4); src.connect(gain).connect(ac.destination); src.start();
  }
  return { set, resume: () => { if (S.sound !== "off" && !src) set(S.sound); else if (ac) ac.resume(); }, volume: (v) => gain && gain.gain.setTargetAtTime(v, ac.currentTime, 0.1), ctx: () => ac };
})();
function chime() {
  try {
    const ac = sound.ctx() || new (window.AudioContext || window.webkitAudioContext)();
    [[880, 0], [1318.5, 0.18], [1760, 0.36]].forEach(([f, d]) => { const o = ac.createOscillator(), g = ac.createGain(), t = ac.currentTime + d; o.frequency.value = f; g.gain.setValueAtTime(0.0001, t); g.gain.exponentialRampToValueAtTime(0.25, t + 0.01); g.gain.exponentialRampToValueAtTime(0.0001, t + 1.2); o.connect(g).connect(ac.destination); o.start(t); o.stop(t + 1.3); });
  } catch {}
}
function pickSound(k) { S.sound = k; saveS(); sound.set(k); render(); }

// ---------- stats ----------
const minsOn = (d) => sessions.filter((s) => K.iso(s.end) === K.iso(d)).reduce((a, s) => a + s.dur / 60, 0);
function streak() { let n = 0, d = K.day(); if (minsOn(d) < S.goal) d = K.addDays(d, -1); while (minsOn(d) >= S.goal) { n++; d = K.addDays(d, -1); } return n; }
const fmtM = (m) => (m >= 60 ? `${Math.floor(m / 60)}h ${Math.round(m % 60)}m` : `${Math.round(m)}m`);

// ---------- screens ----------
function setTab(t) { tab = t; render(); }
function render() {
  applyTheme();
  K.tabs([["timer", "⏱️", "Timer"], ["stats", "📊", "Stats"], ["settings", "⚙️", "Settings"]], tab, setTab);
  ({ timer, stats, settings })[tab]();
}
function timer() {
  const today = minsOn(new Date()), C = 2 * Math.PI * 140;
  $.innerHTML = `<div class="phase">${PH[T.phase]}</div>
    <div class="ring"><svg viewBox="0 0 300 300"><circle cx="150" cy="150" r="140" fill="none" stroke="var(--line)" stroke-width="10"/>
      <circle id="arc" cx="150" cy="150" r="140" fill="none" stroke="var(--pc)" stroke-width="10" stroke-linecap="round" stroke-dasharray="${C}" style="stroke-dashoffset:${C * (T.remaining / T.duration)};transition:stroke-dashoffset .25s linear"/></svg>
      <div class="time"><b id="tm">${fmt(T.remaining)}</b><span class="sub">${PRESETS[S.preset] ? PRESETS[S.preset][0] : "Custom"}</span></div></div>
    <div class="dots">${Array.from({ length: S.before }, (_, i) => `<i class="${i < T.count ? "on" : ""}"></i>`).join("")}</div>
    <div class="ctrl"><button class="sm" onclick="reset()" title="Reset">↺</button><button class="main" onclick="T.running?pause():start()">${T.running ? "❚❚" : "▶"}</button><button class="sm" onclick="skip()" title="Skip">⏭</button></div>
    ${T.phase === "focus" ? `<input class="intent" placeholder="What are you focusing on?" value="${K.esc(T.intention)}" oninput="T.intention=this.value;saveT()">` : ""}
    <div class="card" style="margin-top:14px"><div style="display:flex;justify-content:space-between"><b>Today</b><span class="sub">${fmtM(today)} / ${fmtM(S.goal)}${streak() ? ` · 🔥 ${streak()}` : ""}</span></div>
      <div class="progress" style="margin-top:8px"><div style="width:${Math.min(100, today / S.goal * 100)}%;background:var(--pc)"></div></div></div>
    <div class="sec">Sound</div><div class="soundbar">${Object.entries(SOUNDS).map(([k, l]) => `<span class="chip ${S.sound === k ? "on" : ""}" onclick="pickSound('${k}')">${l}</span>`).join("")}</div>
    ${S.sound !== "off" ? `<input type="range" min="0" max="1" step="0.05" value="${S.volume}" style="width:100%" oninput="S.volume=+this.value;saveS();sound.volume(S.volume)">` : ""}`;
}
function stats() {
  const days = [...Array(7)].map((_, i) => K.addDays(K.day(), i - 6)), mins = days.map(minsOn), max = Math.max(S.goal, ...mins);
  const total = sessions.reduce((a, s) => a + s.dur / 60, 0), byDay = {};
  sessions.forEach((s) => (byDay[K.iso(s.end)] = (byDay[K.iso(s.end)] || 0) + s.dur / 60));
  const best = Math.max(0, ...Object.values(byDay)), recent = sessions.slice(-15).reverse();
  $.innerHTML = `<header class="top"><h1>Stats</h1></header>
    <div class="grid2"><div class="card"><div class="small">Today</div><b style="font-size:22px">${fmtM(minsOn(new Date()))}</b></div><div class="card"><div class="small">Streak</div><b style="font-size:22px">🔥 ${streak()} day${streak() === 1 ? "" : "s"}</b></div>
      <div class="card"><div class="small">All time</div><b style="font-size:22px">${fmtM(total)}</b></div><div class="card"><div class="small">Best day</div><b style="font-size:22px">${fmtM(best)}</b></div></div>
    <div class="sec">Last 7 days</div><div class="card"><div class="bars">${days.map((d, i) => `<div><i style="height:${(mins[i] / max) * 100}%;background:${mins[i] >= S.goal ? "var(--brk)" : "var(--acc)"}"></i>${d.toLocaleDateString(undefined, { weekday: "narrow" })}</div>`).join("")}</div></div>
    <div class="sec">Recent sessions</div>${recent.length ? `<div class="list">${recent.map((s) => `<div class="item"><div class="grow"><b>${K.esc(s.intention || "Focus")}</b><span class="small">${new Date(s.end).toLocaleString(undefined, { weekday: "short", hour: "numeric", minute: "2-digit" })}</span></div><b>${fmtM(s.dur / 60)}</b></div>`).join("")}</div>` : `<div class="empty"><div class="e">🌱</div>Finish a focus session to see it here.</div>`}
    ${sessions.length ? `<button class="gray wide" onclick="K.download('deepwork-sessions.csv',K.csv([['Start','End','Minutes','Intention'],...sessions.map(s=>[new Date(s.start).toISOString(),new Date(s.end).toISOString(),Math.round(s.dur/60),s.intention])]))">Export CSV</button>` : ""}`;
}
function settings() {
  const num = (id, label, v, min, max) => `<div class="field"><label>${label}</label><input type="number" min="${min}" max="${max}" value="${v}" onchange="setNum('${id}',this.value,${min},${max})"></div>`;
  const tog = (id, label) => `<div class="field"><label>${label}</label><span style="flex:1"></span><input type="checkbox" ${S[id] ? "checked" : ""} onchange="S['${id}']=this.checked;saveS()${id === "notify" ? ";if(this.checked)K.notifyPermission()" : ""}"></div>`;
  $.innerHTML = `<header class="top"><h1>Settings</h1></header>
    <div class="sec">Preset</div><div class="chips">${Object.entries(PRESETS).map(([k, p]) => `<span class="chip ${S.preset === k ? "on" : ""}" onclick="usePreset('${k}')">${p[0]} · ${p[1]}/${p[2]}/${p[3]}</span>`).join("")}<span class="chip ${S.preset === "custom" ? "on" : ""}">Custom</span></div>
    <div class="form">${num("focus", "Focus (min)", S.focus, 1, 180)}${num("short", "Short break", S.short, 1, 60)}${num("long", "Long break", S.long, 1, 90)}${num("before", "Sessions per cycle", S.before, 1, 12)}${num("goal", "Daily goal (min)", S.goal, 10, 960)}</div>
    <div class="form">${tog("autoBreaks", "Auto-start breaks")}${tog("autoFocus", "Auto-start focus")}${tog("chime", "Chime")}${tog("notify", "Notifications")}</div>
    <div class="sec">Theme</div><div class="themes">${Object.entries(THEMES).map(([k, t]) => `<div class="${S.theme === k ? "on" : ""}" style="background:linear-gradient(${t[1]},${t[2]});color:${t[3]}" onclick="S.theme='${k}';saveS();render()">${t[0]}</div>`).join("")}</div>
    <p class="small" style="margin-top:16px">Web version of Deep Work. Sessions are saved in this browser. All themes, sounds and presets are unlocked here. Keep the tab open for the chime; iPhone Safari may pause sounds when the screen locks.</p>`;
}
function setNum(id, v, min, max) { S[id] = Math.max(min, Math.min(max, Math.round(+v || min))); if (["focus", "short", "long"].includes(id)) S.preset = Object.keys(PRESETS).find((k) => PRESETS[k][1] === S.focus && PRESETS[k][2] === S.short && PRESETS[k][3] === S.long) || "custom"; saveS(); refreshDuration(); render(); }
function usePreset(k) { const p = PRESETS[k]; Object.assign(S, { preset: k, focus: p[1], short: p[2], long: p[3] }); saveS(); refreshDuration(); render(); }
function refreshDuration() { if (!T.running && T.remaining === T.duration) { T.duration = durFor(T.phase); T.remaining = T.duration; saveT(); } }
if (T.running && T.end && Date.now() >= T.end) finishPhase();
render();
