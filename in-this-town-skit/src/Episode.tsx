import React, {useMemo} from 'react';
import {AbsoluteFill, Easing, Html5Audio, Img, Sequence, interpolate, staticFile, useCurrentFrame} from 'remotion';
import {Caption, createTikTokStyleCaptions} from '@remotion/captions';
import {loadFont} from '@remotion/google-fonts/LilitaOne';
import words from './ep01-words.json';
import lines from './ep01-lines.json';
import sfxCues from './ep01-sfx.json';

const {fontFamily} = loadFont();

export const EP_FPS = 30;
export const EP_FRAMES = Math.round(((lines as {end: number}[])[lines.length - 1].end + 0.8) * EP_FPS);

const RENDERED_FRAMES = Math.floor(((lines as {end: number}[])[lines.length - 1].end + 0.8) * EP_FPS);
const S = (i: number) => (lines as {start: number}[])[i - 1].start;

type W = {w: string; s: number; e: number};

// Stop-words never get the yellow highlight.
const STOP = new Set(['the', 'a', 'an', 'and', 'or', 'to', 'of', 'in', 'on', 'at', 'it', 'i', 'my', 'me', 'he', 'his', 'you', 'by', 'for', 'is', 'was', 'from', 'with', 'they', 'their', 'that', 'this', 'but', 'so', 'if', 'we', 'us']);

const pad = (n: number) => String(n).padStart(5, '0');

const Frames: React.FC = () => {
	const frame = useCurrentFrame();
	return (
		<AbsoluteFill>
			<Img
				src={staticFile(`ep01/frames/${pad(Math.min(frame, RENDERED_FRAMES - 1))}.jpg`)}
				style={{width: '100%', height: '100%', objectFit: 'cover'}}
			/>
		</AbsoluteFill>
	);
};

const outline = (px: number, c = '#000') =>
	[
		[-1, -1],
		[1, -1],
		[-1, 1],
		[1, 1],
		[0, 1],
		[0, -1],
		[1, 0],
		[-1, 0],
	]
		.map(([x, y]) => `${x * px}px ${y * px}px 0 ${c}`)
		.join(',') + ', 0 8px 14px rgba(0,0,0,0.45)';

const Captions: React.FC = () => {
	const frame = useCurrentFrame();
	const ms = (frame / EP_FPS) * 1000;
	const pages = useMemo(() => {
		const ws = words as W[];
		// break pages at sentence ends so a chunk never spans two sentences
		const caps: Caption[] = ws.map((w, i) => ({
			text: (i === 0 ? '' : ' ') + w.w,
			startMs: w.s * 1000,
			endMs: w.e * 1000,
			timestampMs: ((w.s + w.e) / 2) * 1000,
			confidence: 1,
			pageBreakAfter: /[.!?,"]$/.test(w.w),
		}));
		return createTikTokStyleCaptions({captions: caps, combineTokensWithinMilliseconds: 600}).pages;
	}, []);
	const page = pages.find((p, i) => ms >= p.startMs && ms < (pages[i + 1]?.startMs ?? p.startMs + p.durationMs + 400));
	if (!page) return null;
	// one keyword per chunk: the longest non-stop word
	const toks = page.tokens.map((t) => t.text.trim());
	let key = -1;
	toks.forEach((t, i) => {
		const bare = t.replace(/[^a-zA-Z0-9']/g, '').toLowerCase();
		if (STOP.has(bare)) return;
		if (key < 0 || bare.length > toks[key].replace(/[^a-zA-Z0-9']/g, '').length) key = i;
	});
	const pop = interpolate(ms - page.startMs, [0, 110], [0.92, 1], {extrapolateRight: 'clamp', easing: Easing.out(Easing.back(2.5))});
	return (
		<AbsoluteFill style={{top: 1300, alignItems: 'center'}}>
			<div
				style={{
					width: 960,
					textAlign: 'center',
					fontFamily,
					fontSize: 104,
					lineHeight: 1.08,
					textTransform: 'uppercase',
					transform: `scale(${pop})`,
					textShadow: outline(6),
				}}
			>
				{toks.map((t, i) => (
					<span key={i} style={{color: i === key ? '#FFD400' : '#FFFFFF', margin: '0 0.12em', display: 'inline-block'}}>
						{t}
					</span>
				))}
			</div>
		</AbsoluteFill>
	);
};

// Small comic stickers on the words (readable with the sound off).
const STICKERS: {at: number; dur: number; text: string; top: number; rot: number; bg: string; fg: string}[] = [
	{at: S(24), dur: 1.6, text: 'DAY 1', top: 260, rot: -4, bg: '#ffffff', fg: '#111'},
	{at: S(26), dur: 1.4, text: 'DAY 2', top: 260, rot: 3, bg: '#ffffff', fg: '#111'},
	{at: S(28), dur: 1.6, text: 'DAY 3', top: 260, rot: -3, bg: '#ffffff', fg: '#111'},
	{at: S(29) + 0.4, dur: 1.8, text: '6 HOURS LATER…', top: 360, rot: 2, bg: '#1f2a44', fg: '#fff'},
	{at: S(32), dur: 2.6, text: 'FRI 4:59 PM', top: 260, rot: -3, bg: '#ff4d4d', fg: '#fff'},
	{at: S(44), dur: 1.6, text: '140 MEMBERS!', top: 260, rot: 4, bg: '#FFD400', fg: '#111'},
];

const Stickers: React.FC = () => {
	const frame = useCurrentFrame();
	const t = frame / EP_FPS;
	return (
		<>
			{STICKERS.filter((s) => t >= s.at && t < s.at + s.dur).map((s) => {
				const u = t - s.at;
				const sc = interpolate(u, [0, 0.18], [0.4, 1], {extrapolateRight: 'clamp', easing: Easing.out(Easing.back(2.2))});
				return (
					<AbsoluteFill key={s.text} style={{top: s.top, alignItems: 'center'}}>
						<div
							style={{
								fontFamily,
								fontSize: 96,
								color: s.fg,
								background: s.bg,
								padding: '10px 34px 4px',
								borderRadius: 24,
								border: '6px solid #111',
								transform: `rotate(${s.rot}deg) scale(${sc})`,
								boxShadow: '0 10px 0 rgba(0,0,0,0.35)',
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

export const Episode: React.FC = () => {
	return (
		<AbsoluteFill style={{backgroundColor: '#000'}}>
			<Frames />
			<Stickers />
			<Captions />
			<Html5Audio src={staticFile('ep01/voice.wav')} volume={1} />
			{(sfxCues as {at: number; file: string; vol: number}[]).map((c, i) => (
				<Sequence key={i} from={Math.round(c.at * EP_FPS)} layout="none">
					<Html5Audio src={staticFile(`ep01/sfx/${c.file}`)} volume={c.vol} />
				</Sequence>
			))}
		</AbsoluteFill>
	);
};
