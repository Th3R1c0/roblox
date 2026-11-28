import React, {useMemo} from 'react';
import {AbsoluteFill, Easing, Html5Audio, Img, interpolate, random, staticFile, useCurrentFrame} from 'remotion';
import {loadFont} from '@remotion/google-fonts/Montserrat';
import words from './ep01v3-words.json';
import lines from './ep01v3-lines.json';
import nz from './nz_main.json';

const {fontFamily} = loadFont('normal', {weights: ['800', '900'], subsets: ['latin']});

export const V3_FPS = 30;
const DUR = (lines as {end: number}[])[lines.length - 1].end + 0.8;
export const V3_FRAMES = Math.floor(DUR * V3_FPS);
const RENDERED = V3_FRAMES; // frames on disk: public/ep01v3/frames/00000.jpg ...
const pad = (n: number) => String(n).padStart(5, '0');
const YELLOW = '#FFE600';

type W = {w: string; s: number; e: number};

// ---------------------------------------------------------------- picture
const Frames: React.FC = () => {
	const f = useCurrentFrame();
	return (
		<Img src={staticFile(`ep01v3/frames/${pad(Math.min(f, RENDERED - 1))}.jpg`)} style={{width: 1080, height: 1920, position: 'absolute'}} />
	);
};

// ---------------------------------------------------------------- captions: one big word at a time ("Story Classic")
const KEY = new Set(
	'auckland zealand club roblox oars symonds chess l law rain raining appealing engineering hi-vis o-week huge one me mission biggest convert everyone expo quad clock domino\'s first-year café princes yes join didn\'t yellow blue green contagious blocks baseplate lost obby dessert respawn friday kate edger lobby speed server full hundred whole university uoa wellington you sign knees stiffening newest comment top two'
		.split(' '),
);
const bare = (w: string) => w.toLowerCase().replace(/[^a-z0-9'é-]/g, '');

const Captions: React.FC = () => {
	const f = useCurrentFrame();
	const t = f / V3_FPS;
	const ws = words as W[];
	const idx = useMemo(() => ws.map((w, i) => ({...w, end: Math.min(ws[i + 1]?.s ?? w.e + 0.4, w.e + 0.35)})), [ws]);
	const cur = idx.find((w) => t >= w.s && t < Math.max(w.end, w.s + 0.12));
	if (!cur) return null;
	const u = t - cur.s;
	const sc = interpolate(u, [0, 0.07, 0.14], [0.55, 1.12, 1], {extrapolateRight: 'clamp', easing: Easing.out(Easing.quad)});
	const text = cur.w.replace(/["“”]/g, '').replace(/[.,:!?]$/, '').toUpperCase();
	const key = KEY.has(bare(cur.w));
	const size = text.length > 10 ? 118 : text.length > 7 ? 138 : 158;
	return (
		<AbsoluteFill style={{top: 1080, height: 260, left: 70, width: 830, alignItems: 'center', justifyContent: 'center'}}>
			<div
				style={{
					fontFamily,
					fontWeight: 900,
					fontSize: size,
					letterSpacing: -2,
					color: key ? YELLOW : '#FFFFFF',
					WebkitTextStroke: '16px #000',
					paintOrder: 'stroke fill',
					transform: `scale(${sc}) rotate(${key ? -2 : 0}deg)`,
					textShadow: '0 10px 0 rgba(0,0,0,0.55), 0 14px 24px rgba(0,0,0,0.35)',
					whiteSpace: 'nowrap',
				}}
			>
				{text}
			</div>
		</AbsoluteFill>
	);
};

// ---------------------------------------------------------------- stickers (sound-off readability), upper safe area
type St = {at: number; dur: number; text: string; top?: number; rot?: number; bg?: string; fg?: string; size?: number; bubble?: boolean};
const STICKERS: St[] = [
	{at: 9.82, dur: 1.25, text: 'OBJECTION!', bg: '#D7263D', fg: '#fff', rot: -5},
	{at: 12.08, dur: 0.9, text: 'APPEAL #47', bg: '#fff', fg: '#111', rot: 3},
	{at: 15.9, dur: 0.55, text: 'DAY 94 IN HI-VIS', bg: '#FF8A00', fg: '#111', rot: -3, size: 70},
	{at: 21.1, dur: 0.75, text: 'MEMBERS: 1', bg: '#fff', fg: '#111', rot: -3},
	{at: 33.3, dur: 1.55, text: '☕ Roblox Café, Princes St?', bubble: true, size: 62},
	{at: 35.98, dur: 0.5, text: 'REJECTED', bg: '#D7263D', fg: '#fff', rot: 8},
	{at: 38.34, dur: 0.95, text: 'SKIN: YELLOW ✓', bg: YELLOW, fg: '#111', rot: -3, size: 76},
	{at: 39.34, dur: 0.95, text: 'SHIRT: BLUE ✓', bg: '#0D69AC', fg: '#fff', rot: 3, size: 76},
	{at: 40.36, dur: 0.5, text: 'PANTS: GREEN ✓', bg: '#4B974B', fg: '#fff', rot: -3, size: 76},
	{at: 42.16, dur: 0.72, text: '☣ CONTAGIOUS', bg: YELLOW, fg: '#111', rot: 4},
	{at: 48.02, dur: 0.95, text: 'CASE LOST 😁', bg: '#fff', fg: '#111', rot: -4},
	{at: 50.36, dur: 0.4, text: 'OBBY TIME', bg: '#22c55e', fg: '#fff', rot: 3},
	{at: 52.18, dur: 0.6, text: 'RESPAWNED ✓', bg: '#7dd3fc', fg: '#111', rot: -3},
	{at: 54.0, dur: 0.45, text: 'FRIDAY', bg: '#fff', fg: '#111', rot: 3},
	{at: 70.46, dur: 0.55, text: '*CREAK*', bg: '#fff', fg: '#111', rot: -6},
];
const Stickers: React.FC = () => {
	const f = useCurrentFrame();
	const t = f / V3_FPS;
	return (
		<>
			{STICKERS.filter((s) => t >= s.at && t < s.at + s.dur).map((s) => {
				const u = t - s.at;
				const sc = interpolate(u, [0, 0.12, 0.2], [0.3, 1.15, 1], {extrapolateRight: 'clamp'});
				const out = interpolate(t, [s.at + s.dur - 0.08, s.at + s.dur], [1, 0], {extrapolateLeft: 'clamp', extrapolateRight: 'clamp'});
				return (
					<AbsoluteFill key={s.at} style={{top: s.top ?? 300, height: 260, left: 60, width: 860, alignItems: 'center', justifyContent: 'center', opacity: out}}>
						<div
							style={{
								fontFamily,
								fontWeight: 900,
								fontSize: s.size ?? 88,
								color: s.bubble ? '#111' : s.fg,
								background: s.bubble ? '#fff' : s.bg,
								padding: s.bubble ? '26px 40px' : '12px 36px',
								borderRadius: s.bubble ? 80 : 22,
								border: '7px solid #111',
								transform: `rotate(${s.rot ?? 0}deg) scale(${sc})`,
								boxShadow: '0 12px 0 rgba(0,0,0,0.4)',
								whiteSpace: 'nowrap',
							}}
						>
							{s.text}
						</div>
					</AbsoluteFill>
				);
			})}
		</>
	);
};

// ---------------------------------------------------------------- speed run timer + member counter HUD
const Hud: React.FC = () => {
	const t = useCurrentFrame() / V3_FPS;
	let node: React.ReactNode = null;
	if (t >= 56.0 && t < 57.47) {
		const s = (t - 56.0) * 7.3 + 3.21;
		node = <span>⏱ 00:{s.toFixed(2).padStart(5, '0')}</span>;
	} else if (t >= 60.2 && t < 63.18) {
		const n = t < 61.1 ? Math.round(interpolate(t, [60.2, 60.7], [1, 200], {extrapolateRight: 'clamp'})) : t < 62.1 ? Math.round(interpolate(t, [61.1, 61.6], [200, 500], {extrapolateRight: 'clamp'})) : null;
		node = <span>MEMBERS: {n === null ? 'ALL OF UoA' : n}</span>;
	}
	if (!node) return null;
	return (
		<AbsoluteFill style={{top: 250, height: 200, alignItems: 'center', justifyContent: 'center'}}>
			<div style={{fontFamily, fontWeight: 900, fontSize: 80, color: '#fff', background: 'rgba(10,10,20,0.78)', border: `6px solid ${YELLOW}`, borderRadius: 26, padding: '12px 36px', fontVariantNumeric: 'tabular-nums'}}>
				{node}
			</div>
		</AbsoluteFill>
	);
};

// ---------------------------------------------------------------- impact flashes, speed lines, vignettes
const FLASH = [24.1, 38.34, 39.34, 40.36, 42.16, 62.42, 67.22, 77.18, 9.82];
const Flash: React.FC = () => {
	const t = useCurrentFrame() / V3_FPS;
	const o = Math.max(0, ...FLASH.map((a) => interpolate(t - a, [0, 0.035, 0.14], [0, 0.7, 0], {extrapolateLeft: 'clamp', extrapolateRight: 'clamp'})));
	return o > 0 ? <AbsoluteFill style={{background: '#fff', opacity: o}} /> : null;
};
const SPEED: [number, number, number][] = [
	[18.0, 18.42, 0.6], [25.72, 27.88, 0.35], [29.4, 30.1, 0.5], [56.02, 57.47, 0.9], [15.5, 15.95, 0.5], [64.62, 65.2, 0.5], [67.72, 68.4, 0.55],
];
const SpeedLines: React.FC = () => {
	const f = useCurrentFrame();
	const t = f / V3_FPS;
	const on = SPEED.find(([a, b]) => t >= a && t < b);
	if (!on) return null;
	const k = Math.floor(f / 2);
	const lines = Array.from({length: 46}, (_, i) => {
		const a = random(`a${i}-${k}`) * Math.PI * 2;
		const r0 = 520 + random(`r${i}-${k}`) * 260;
		const len = 260 + random(`l${i}-${k}`) * 520;
		const w = 3 + random(`w${i}-${k}`) * 9;
		const cx = 540, cy = 860;
		return (
			<line key={i} x1={cx + Math.cos(a) * r0} y1={cy + Math.sin(a) * r0 * 1.6} x2={cx + Math.cos(a) * (r0 + len)} y2={cy + Math.sin(a) * (r0 + len) * 1.6} stroke="#fff" strokeWidth={w} strokeLinecap="round" opacity={0.85} />
		);
	});
	return (
		<svg width={1080} height={1920} style={{position: 'absolute', opacity: on[2]}}>
			{lines}
		</svg>
	);
};
// rain streaks over the Law Students' Society beat
const Rain: React.FC = () => {
	const f = useCurrentFrame();
	const t = f / V3_FPS;
	if (t < 8.86 || t >= 12.97) return null;
	const drops = Array.from({length: 140}, (_, i) => {
		const x0 = random(`rx${i}`) * 1300 - 110;
		const sp = 2600 + random(`rs${i}`) * 900;
		const y = ((random(`ry${i}`) * 2200 + t * sp) % 2200) - 200;
		const len = 60 + random(`rl${i}`) * 70;
		const x = x0 - y * 0.12;
		return <line key={i} x1={x} y1={y} x2={x - len * 0.12} y2={y + len} stroke="#dfe9f5" strokeWidth={2 + random(`rw${i}`) * 2.5} opacity={0.55} strokeLinecap="round" />;
	});
	return (
		<svg width={1080} height={1920} style={{position: 'absolute'}}>
			{drops}
		</svg>
	);
};
const Vignette: React.FC = () => {
	const t = useCurrentFrame() / V3_FPS;
	const evil = interpolate(t, [25.6, 25.9, 27.7, 27.9], [0, 1, 1, 0], {extrapolateLeft: 'clamp', extrapolateRight: 'clamp'});
	const dark = interpolate(t, [36.4, 36.7, 37.7, 37.9], [0, 1, 1, 0], {extrapolateLeft: 'clamp', extrapolateRight: 'clamp'});
	if (evil <= 0 && dark <= 0) return null;
	return (
		<>
			{evil > 0 && <AbsoluteFill style={{background: 'radial-gradient(ellipse at 50% 42%, rgba(0,0,0,0) 38%, rgba(90,0,30,0.75) 100%)', opacity: evil}} />}
			{dark > 0 && <AbsoluteFill style={{background: 'radial-gradient(ellipse at 50% 45%, rgba(0,0,0,0) 35%, rgba(0,0,10,0.8) 100%)', opacity: dark}} />}
		</>
	);
};

// ---------------------------------------------------------------- New Zealand map turning yellow / blue / green
const LON0 = 166.3, LON1 = 178.7, LAT0 = -34.2, LAT1 = -47.4;
const proj = (lon: number, lat: number): [number, number] => {
	const x = 110 + ((lon - LON0) / (LON1 - LON0)) * 860;
	const y = 330 + ((lat - LAT0) / (LAT1 - LAT0)) * 1260;
	return [x, y];
};
const NZ_PATH = (nz as number[][][]).map((ring) => 'M' + ring.map(([lo, la]) => proj(lo, la).map((v) => v.toFixed(1)).join(',')).join('L') + 'Z').join(' ');
const AKL = proj(174.76, -36.85);
const WLG = proj(174.78, -41.29);

const NZMap: React.FC<{from: number; to: number; spread: [number, number][]; title: string}> = ({from, to, spread, title}) => {
	const t = useCurrentFrame() / V3_FPS;
	if (t < from || t >= to) return null;
	const fade = interpolate(t, [from, from + 0.18, to - 0.15, to], [0, 1, 1, 0], {extrapolateLeft: 'clamp', extrapolateRight: 'clamp'});
	const zoom = interpolate(t, [from, to], [1.12, 1.0]);
	const r = interpolate(t, spread.map((s) => s[0]), spread.map((s) => s[1]), {extrapolateLeft: 'clamp', extrapolateRight: 'clamp'});
	const pin = (p: [number, number], label: string, at: number, left = false) => {
		const s = interpolate(t, [at, at + 0.15], [0, 1], {extrapolateLeft: 'clamp', extrapolateRight: 'clamp', easing: Easing.out(Easing.back(2))});
		return (
			<g transform={`translate(${p[0]},${p[1]}) scale(${s})`}>
				<circle r={18} fill="#fff" stroke="#111" strokeWidth={6} />
				<text x={left ? -30 : 30} y={14} textAnchor={left ? 'end' : 'start'} fontFamily={fontFamily} fontWeight={900} fontSize={48} fill="#fff" stroke="#111" strokeWidth={10} paintOrder="stroke">
					{label}
				</text>
			</g>
		);
	};
	return (
		<AbsoluteFill style={{background: 'linear-gradient(180deg,#0b3954 0%,#087e8b 100%)', opacity: fade}}>
			<svg width={1080} height={1920} style={{transform: `scale(${zoom})`, transformOrigin: `${AKL[0]}px ${AKL[1]}px`}}>
				<defs>
					<clipPath id="nzclip">
						<path d={NZ_PATH} />
					</clipPath>
					<pattern id="dots" width={26} height={26} patternUnits="userSpaceOnUse">
						<rect width={26} height={26} fill="rgba(0,0,0,0)" />
						<rect x={4} y={4} width={10} height={10} rx={2} fill="rgba(255,255,255,0.18)" />
					</pattern>
				</defs>
				<path d={NZ_PATH} fill="#6b8f5a" stroke="#fff" strokeWidth={6} strokeLinejoin="round" />
				<g clipPath="url(#nzclip)">
					<circle cx={AKL[0]} cy={AKL[1]} r={r * 1.0 + 1} fill="#4B974B" />
					<circle cx={AKL[0]} cy={AKL[1]} r={Math.max(0, r * 0.82)} fill="#0D69AC" />
					<circle cx={AKL[0]} cy={AKL[1]} r={Math.max(0, r * 0.62)} fill={YELLOW} />
					<rect width={1080} height={1920} fill="url(#dots)" />
				</g>
				<path d={NZ_PATH} fill="none" stroke="#111" strokeWidth={4} opacity={0.5} />
				{pin(AKL, 'AUCKLAND', from + 0.1)}
				{t > 65.6 || from > 70 ? pin(WLG, 'WELLINGTON', Math.min(65.76, from + 0.3), true) : null}
			</svg>
			<AbsoluteFill style={{top: 120, height: 200, alignItems: 'center'}}>
				<div style={{fontFamily, fontWeight: 900, fontSize: 70, color: '#fff', WebkitTextStroke: '10px #111', paintOrder: 'stroke fill'}}>{title}</div>
			</AbsoluteFill>
		</AbsoluteFill>
	);
};

// ---------------------------------------------------------------- the club's own logo (no university or Roblox branding)
const ClubLogo: React.FC<{size: number}> = ({size}) => (
	<svg width={size} height={size} viewBox="0 0 200 200">
		<rect x={14} y={14} width={172} height={172} rx={36} fill={YELLOW} stroke="#111" strokeWidth={12} />
		<rect x={44} y={112} width={112} height={44} rx={8} fill="#0D69AC" stroke="#111" strokeWidth={8} />
		<rect x={58} y={118} width={36} height={32} fill="#4B974B" />
		<rect x={106} y={118} width={36} height={32} fill="#4B974B" />
		<text x={100} y={98} textAnchor="middle" fontFamily={fontFamily} fontWeight={900} fontSize={74} fill="#111">
			RC
		</text>
	</svg>
);

const JoinCard: React.FC = () => {
	const t = useCurrentFrame() / V3_FPS;
	const from = 78.4;
	if (t < from) return null;
	const u = t - from;
	const sc = interpolate(u, [0, 0.18, 0.3], [0.5, 1.06, 1], {extrapolateRight: 'clamp'});
	const bob = Math.sin(t * 4) * 6;
	return (
		<AbsoluteFill style={{alignItems: 'center', top: 250}}>
			<div style={{transform: `scale(${sc}) translateY(${bob}px)`, background: 'rgba(12,12,24,0.86)', border: `8px solid ${YELLOW}`, borderRadius: 48, padding: '40px 56px', width: 820, textAlign: 'center', boxShadow: '0 18px 0 rgba(0,0,0,0.4)'}}>
				<div style={{display: 'flex', justifyContent: 'center'}}>
					<ClubLogo size={200} />
				</div>
				<div style={{fontFamily, fontWeight: 900, fontSize: 92, color: '#fff', lineHeight: 1.0, marginTop: 18}}>
					JOIN THE <span style={{color: YELLOW}}>UoA ROBLOX CLUB</span>
				</div>
				<div style={{fontFamily, fontWeight: 800, fontSize: 40, color: '#cfd8ff', marginTop: 18}}>a student club at the University of Auckland</div>
				<div style={{fontFamily, fontWeight: 900, fontSize: 50, color: '#fff', marginTop: 26, background: '#0D69AC', borderRadius: 20, padding: '10px 20px', border: '5px solid #111'}}>
					💬 Which club would you convert first?
				</div>
			</div>
		</AbsoluteFill>
	);
};

export const Ep01v3: React.FC = () => (
	<AbsoluteFill style={{backgroundColor: '#000'}}>
		<Frames />
		<Rain />
		<Vignette />
		<SpeedLines />
		<Flash />
		<NZMap from={65.5} to={67.75} spread={[[65.5, 10], [65.9, 120], [66.6, 520], [67.3, 1500]]} title="NEXT STOP:" />
		<NZMap from={77.25} to={78.47} spread={[[77.25, 300], [77.9, 1600]]} title="THE BIGGEST IN NZ" />
		<Stickers />
		<Hud />
		<JoinCard />
		<Captions />
		<Html5Audio src={staticFile('ep01v3/mix.wav')} volume={1} />
	</AbsoluteFill>
);
