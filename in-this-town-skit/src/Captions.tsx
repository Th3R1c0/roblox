import React, {useMemo} from 'react';
import {AbsoluteFill, Easing, interpolate, useCurrentFrame} from 'remotion';
import {Caption, createTikTokStyleCaptions} from '@remotion/captions';
import {FPS, VO_LINES} from './timeline';

// No forced alignment yet: split each line's measured duration across its words by character count.
function estimateCaptions(): Caption[] {
  const out: Caption[] = [];
  // The last line is shown as the big punchline card instead (see Overlays).
  for (const line of VO_LINES.slice(0, -1)) {
    const words = line.text.split(/\s+/).filter(Boolean);
    const weights = words.map((w) => w.length + 2);
    const total = weights.reduce((a, b) => a + b, 0);
    let t = line.start * 1000;
    words.forEach((w, i) => {
      const d = (weights[i] / total) * line.duration * 1000;
      out.push({text: (i === 0 ? '' : ' ') + w, startMs: t, endMs: t + d, timestampMs: t + d / 2, confidence: 1, pageBreakAfter: i === words.length - 1});
      t += d;
    });
  }
  return out;
}

const textShadow = [
  '-6px -6px 0 #000',
  '6px -6px 0 #000',
  '-6px 6px 0 #000',
  '6px 6px 0 #000',
  '0 6px 0 #000',
  '0 -6px 0 #000',
  '6px 0 0 #000',
  '-6px 0 0 #000',
  '0 14px 18px rgba(0,0,0,0.45)',
].join(',');

export const Captions: React.FC = () => {
  const frame = useCurrentFrame();
  const ms = (frame / FPS) * 1000;
  const {pages} = useMemo(
    () => createTikTokStyleCaptions({captions: estimateCaptions(), combineTokensWithinMilliseconds: 650}),
    [],
  );
  const page = pages.find((p) => ms >= p.startMs && ms < p.startMs + p.durationMs + 250);
  if (!page) return null;
  const last = page.tokens[page.tokens.length - 1];
  if (ms > last.toMs + 250) return null;
  const pop = interpolate(ms - page.startMs, [0, 120], [0.8, 1], {extrapolateRight: 'clamp', easing: Easing.out(Easing.back(3))});

  return (
    <AbsoluteFill style={{justifyContent: 'flex-start', alignItems: 'center', top: 1290}}>
      <div
        style={{
          width: 960,
          textAlign: 'center',
          fontFamily: '"Arial Black", "Arial Rounded MT Bold", Impact, sans-serif',
          fontWeight: 900,
          fontSize: 92,
          lineHeight: 1.12,
          textTransform: 'uppercase',
          transform: `scale(${pop})`,
          textShadow,
          letterSpacing: 1,
        }}
      >
        {page.tokens.map((tok, i) => {
          const active = ms >= tok.fromMs && ms < tok.toMs + 80;
          return (
            <span
              key={i}
              style={{
                color: active ? '#ffe135' : '#ffffff',
                display: 'inline-block',
                margin: '0 0.2em',
                transform: active ? 'scale(1.06) translateY(-4px)' : 'none',
              }}
            >
              {tok.text.trim()}
            </span>
          );
        })}
      </div>
    </AbsoluteFill>
  );
};

