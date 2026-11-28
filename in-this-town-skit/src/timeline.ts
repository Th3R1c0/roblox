import vo from './vo.json';

export const FPS = 30;
export const WIDTH = 1080;
export const HEIGHT = 1920;
export const DURATION_S = 20;
export const DURATION_FRAMES = DURATION_S * FPS;

export const sec = (s: number) => Math.round(s * FPS);

// Shot boundaries in seconds.
export const SHOTS = {
  establishing: [0, 3.6],
  broke: [3.6, 7.6],
  richArrives: [7.6, 11.6],
  handoff: [11.6, 15.6],
  mansion: [15.6, 20],
} as const;

// When each voice line starts (seconds).
const VO_START: Record<string, number> = {
  l1: 0.5,
  l2: 3.8,
  l3: 5.7,
  l4: 7.9,
  l5: 11.9,
  l6: 17.2,
};

export type VoLine = {id: string; text: string; duration: number; start: number};

export const VO_LINES: VoLine[] = (vo as {id: string; text: string; duration: number}[]).map((l) => ({
  ...l,
  start: VO_START[l.id],
}));

// Story beats used by the 3D scene (seconds).
export const BEATS = {
  richWalkStart: 7.7,
  richWalkEnd: 9.9,
  richWave: 10.0,
  bagOut: 12.0,
  bagToNoob: 13.4,
  noobStand: 13.4,
  noobJump: 14.1,
  walkStart: 16.0,
};

export const SFX = {
  ching: 13.4,
  boing: 14.1,
};
