import React from 'react';
import {AbsoluteFill, Easing, interpolate, useCurrentFrame} from 'remotion';
import {BEATS, FPS, SHOTS} from './timeline';

const clamp = {extrapolateLeft: 'clamp', extrapolateRight: 'clamp'} as const;
const FONT = '"Arial Black", Impact, sans-serif';
const outline = '-5px -5px 0 #000, 5px -5px 0 #000, -5px 5px 0 #000, 5px 5px 0 #000, 0 10px 14px rgba(0,0,0,.4)';

// Game-style Robux counter: 0 while broke, rolls up to a huge number after the hand-off.
const RobuxHud: React.FC<{t: number}> = ({t}) => {
  if (t < SHOTS.broke[0] || t >= SHOTS.mansion[0]) return null;
  const roll = interpolate(t, [BEATS.bagToNoob, BEATS.bagToNoob + 1.2], [0, 999_999_999], {...clamp, easing: Easing.out(Easing.cubic)});
  const value = Math.round(roll).toLocaleString('en-US');
  const bump = t > BEATS.bagToNoob && t < BEATS.bagToNoob + 1.3 ? 1 + 0.08 * Math.sin((t - BEATS.bagToNoob) * 40) : 1;
  const zero = roll < 1;
  return (
    <div
      style={{
        position: 'absolute',
        top: 120,
        right: 50,
        display: 'flex',
        alignItems: 'center',
        gap: 18,
        padding: '18px 30px',
        borderRadius: 26,
        background: 'rgba(20,20,24,0.72)',
        border: '4px solid rgba(255,255,255,0.25)',
        transform: `scale(${bump})`,
        transformOrigin: 'right center',
      }}
    >
      <div
        style={{
          width: 64,
          height: 64,
          borderRadius: 16,
          background: '#f6c428',
          color: '#1d1d1d',
          fontFamily: FONT,
          fontSize: 34,
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'center',
          transform: 'rotate(45deg)',
        }}
      >
        <span style={{transform: 'rotate(-45deg)'}}>R$</span>
      </div>
      <div style={{fontFamily: FONT, fontSize: 58, color: zero ? '#ff5a5a' : '#7dff7a'}}>{value}</div>
    </div>
  );
};

// Final punchline card.
const Punchline: React.FC<{t: number}> = ({t}) => {
  const start = 17.2;
  if (t < start) return null;
  const s = interpolate(t, [start, start + 0.35], [0.3, 1], {...clamp, easing: Easing.out(Easing.back(2.2))});
  const wobble = Math.sin((t - start) * 6) * 2;
  return (
    <AbsoluteFill style={{alignItems: 'center', top: 260}}>
      <div
        style={{
          transform: `scale(${s}) rotate(${wobble - 3}deg)`,
          fontFamily: FONT,
          fontSize: 120,
          lineHeight: 1.05,
          textAlign: 'center',
          color: '#ffe135',
          textShadow: outline,
        }}
      >
        DAY 1 OF
        <br />
        BEING RICH 💰
      </div>
    </AbsoluteFill>
  );
};

export const Overlays: React.FC = () => {
  const t = useCurrentFrame() / FPS;
  return (
    <>
      <RobuxHud t={t} />
      <Punchline t={t} />
    </>
  );
};
