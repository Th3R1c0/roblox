import React, {useLayoutEffect} from 'react';
import {useThree} from '@react-three/fiber';
import * as THREE from 'three';
import {Easing, interpolate, useCurrentFrame} from 'remotion';
import {BEATS, FPS, SHOTS} from '../timeline';
import {Character, CharacterColors} from './Character';
import {RobuxBag, SKY, Town} from './Town';
import type {Expression} from './faces';

type V3 = [number, number, number];

const NOOB: CharacterColors = {skin: '#f5cd30', torso: '#1f7bd6', legs: '#4aa83d'};
const RICH: CharacterColors = {skin: '#f5cd30', torso: '#f6c428', legs: '#1e1e24', arms: '#f6c428'};

const ease = Easing.inOut(Easing.cubic);
const clamp = {extrapolateLeft: 'clamp', extrapolateRight: 'clamp'} as const;

const lerpV = (a: V3, b: V3, t: number): V3 => [a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t];

// Progress (0..1, eased) of time t between a and b.
const prog = (t: number, a: number, b: number, easing = ease) => interpolate(t, [a, b], [0, 1], {...clamp, easing});

const inShot = (t: number, s: readonly [number, number]) => t >= s[0] && t < s[1];

const CameraRig: React.FC<{pos: V3; target: V3; fov: number}> = ({pos, target, fov}) => {
  const {camera} = useThree();
  useLayoutEffect(() => {
    const cam = camera as THREE.PerspectiveCamera;
    cam.position.set(...pos);
    cam.fov = fov;
    cam.near = 0.1;
    cam.far = 600;
    cam.updateProjectionMatrix();
    cam.lookAt(...target);
  });
  return null;
};

const SceneBackground: React.FC = () => {
  const {scene} = useThree();
  useLayoutEffect(() => {
    scene.background = SKY;
    scene.fog = new THREE.Fog(SKY, 90, 220);
  }, [scene]);
  return null;
};

function camera(t: number): {pos: V3; target: V3; fov: number} {
  if (inShot(t, SHOTS.establishing)) {
    const p = prog(t, 0, 3.6, Easing.out(Easing.quad));
    return {pos: lerpV([9, 24, 9.5], [4.5, 5.5, 8.5], p), target: lerpV([0, 0, -5], [0, 2.2, -4.6], p), fov: 55};
  }
  if (inShot(t, SHOTS.broke)) {
    const p = prog(t, 3.6, 7.6, Easing.linear);
    return {pos: lerpV([0.6, 3.9, 2.2], [0.2, 3.75, 0.4], p), target: [0, 3.35, -4.6], fov: 42};
  }
  if (inShot(t, SHOTS.richArrives)) {
    const rx = richWalkX(t);
    const p = prog(t, 7.6, 11.6, Easing.linear);
    return {pos: lerpV([-3, 3.8, 9.5], [-2, 3.9, 8.5], p), target: [Math.max(1.6, rx * 0.55), 2.9, -3], fov: 55};
  }
  if (inShot(t, SHOTS.handoff)) {
    const p = prog(t, 11.6, 15.6, Easing.linear);
    // small camera shake on the jump landing
    const shake = t > 14.6 && t < 15.0 ? Math.sin(t * 90) * 0.08 * (15.0 - t) * 2.5 : 0;
    return {pos: lerpV([-5.5, 4.6, 9], [-4.5, 4.8, 7.8], p).map((v, i) => (i === 1 ? v + shake : v)) as V3, target: [1.2, 4.2, -3.4], fov: 58};
  }
  // mansion walk: lead in front of the pair looking back at them, then orbit behind to reveal the mansion
  const wx = walkX(t);
  const p = prog(t, 17.6, 19.4, Easing.inOut(Easing.cubic));
  const a = p * Math.PI;
  const R = 9.5 + 3.5 * p - 1.5 * Math.sin(a);
  const center: V3 = [wx, 3.4, 0];
  const pos: V3 = [center[0] + Math.cos(a) * R, 4.4 + 6 * p, Math.sin(a) * R];
  return {pos, target: lerpV(center, [wx + 10, 5, 0], p), fov: 60};
}

const richWalkX = (t: number) => interpolate(t, [BEATS.richWalkStart, BEATS.richWalkEnd], [17, 3.2], clamp);
const walkX = (t: number) => interpolate(t, [BEATS.walkStart, 20], [1.5, 27], clamp);

// Position of the rich kid's right hand when the arm is held straight forward.
function rightHand(root: V3, rotY: number): V3 {
  const f: V3 = [Math.sin(rotY), 0, Math.cos(rotY)];
  const r: V3 = [-Math.cos(rotY), 0, Math.sin(rotY)]; // character's right = local -x
  return [root[0] + f[0] * 2.0 + r[0] * 1.5, root[1] + 3.6, root[2] + f[2] * 2.0 + r[2] * 1.5];
}

export const Scene: React.FC = () => {
  const frame = useCurrentFrame();
  const t = frame / FPS;
  const cam = camera(t);

  // ---------------- Noob ----------------
  let noobPos: V3 = [0, -1.1, -4.6];
  let noobRot = 0;
  let noobExpr: Expression = 'sad';
  let noobPose: Record<string, number> = {sit: 1, headPitch: 0.22};
  const stand = prog(t, BEATS.noobStand, BEATS.noobStand + 0.35);
  if (t < BEATS.walkStart - 0.4) {
    // head shake on "Zero."
    const shake = t > 6.6 && t < 7.4 ? Math.sin((t - 6.6) * 22) * 0.35 : 0;
    noobPose = {sit: 1 - stand, headPitch: 0.22 * (1 - stand), headYaw: shake};
    noobPos = [0, -1.1 + 1.5 * stand, -4.6];
    if (t > 9.0) noobExpr = 'shocked';
    if (t > 9.0 && t < BEATS.noobStand) noobPose.headPitch = 0;
    if (t > BEATS.noobStand) noobExpr = 'happy';
    // jump with arms up
    const jt = (t - BEATS.noobJump) / 0.6;
    if (jt > 0 && jt < 1) noobPos = [0, 0.4 + 3.2 * 4 * jt * (1 - jt), -4.6];
    if (t > BEATS.noobJump - 0.2) noobPose.armsUp = prog(t, BEATS.noobJump - 0.2, BEATS.noobJump);
    noobPose.wavePhase = t * 14;
    if (t >= BEATS.noobStand) noobRot = interpolate(t, [BEATS.noobStand, BEATS.noobStand + 0.4], [0, 0.35], clamp);
  }

  // ---------------- Rich kid ----------------
  let richPos: V3 = [richWalkX(t), 0, -2.2];
  let richRot = -Math.PI / 2;
  const richExpr: Expression = 'smug';
  let richPose: Record<string, number> = {};
  if (t >= BEATS.richWalkStart && t < BEATS.richWalkEnd) {
    richPose = {walk: 1, walkPhase: (t - BEATS.richWalkStart) * 11};
  }
  if (t >= BEATS.richWalkEnd) {
    richRot = interpolate(t, [BEATS.richWalkEnd, BEATS.richWalkEnd + 0.3], [-Math.PI / 2, -0.5], clamp);
    const waving = t >= BEATS.richWave && t < 11.6;
    richPose = {wave: waving ? prog(t, BEATS.richWave, BEATS.richWave + 0.25) : 0, wavePhase: t * 16};
  }
  if (t >= 11.6) {
    richRot = -1.15;
    richPose = {holdOut: t < BEATS.bagToNoob + 0.2 ? prog(t, 11.7, BEATS.bagOut) : 1 - prog(t, BEATS.bagToNoob + 0.2, BEATS.bagToNoob + 0.6)};
  }

  // ---------------- Bag ----------------
  let bag: {pos: V3; scale: number} | null = null;
  if (t >= BEATS.bagOut && t < BEATS.walkStart - 0.4) {
    const hand = rightHand(richPos, richRot);
    const inHand: V3 = [hand[0], hand[1] - 1.9, hand[2]];
    const overHead: V3 = [noobPos[0], noobPos[1] + 6.9, noobPos[2] + 0.2];
    const move = prog(t, BEATS.bagToNoob, BEATS.bagToNoob + 0.55, Easing.inOut(Easing.back(1.4)));
    const pop = interpolate(t, [BEATS.bagOut, BEATS.bagOut + 0.25], [0, 1], {...clamp, easing: Easing.out(Easing.back(2))});
    bag = {pos: lerpV(inHand, overHead, move), scale: pop * 1.05};
    if (t > BEATS.bagToNoob) noobPose.armsUp = Math.max(noobPose.armsUp ?? 0, prog(t, BEATS.bagToNoob + 0.2, BEATS.bagToNoob + 0.5));
  }

  // ---------------- Final walk to the mansion (new setup after the cut) ----------------
  if (t >= SHOTS.mansion[0]) {
    const x = walkX(t);
    const walking = t >= BEATS.walkStart ? 1 : 0;
    const phase = (t - BEATS.walkStart) * 10;
    noobPos = [x, 0, -2.0];
    richPos = [x, 0, 2.0];
    noobRot = Math.PI / 2;
    richRot = Math.PI / 2;
    noobExpr = 'happy';
    noobPose = {walk: walking, walkPhase: phase, armsUp: 1, wavePhase: 0};
    richPose = {walk: walking, walkPhase: phase + Math.PI};
    const bob = walking ? Math.abs(Math.sin(phase)) * 0.15 : 0;
    bag = {pos: [x, 6.9 + bob, -2.0], scale: 1.05};
  }

  return (
    <>
      <SceneBackground />
      <CameraRig {...cam} />
      <hemisphereLight args={['#dff3ff', '#6a8f4a', 0.9]} />
      <ambientLight intensity={0.35} />
      <directionalLight
        position={[30, 45, 25]}
        intensity={2.2}
        castShadow
        shadow-mapSize-width={2048}
        shadow-mapSize-height={2048}
        shadow-camera-left={-45}
        shadow-camera-right={45}
        shadow-camera-top={45}
        shadow-camera-bottom={-45}
        shadow-camera-near={1}
        shadow-camera-far={150}
        shadow-bias={-0.0005}
      />
      <Town />
      <Character position={noobPos} rotationY={noobRot} colors={NOOB} expression={noobExpr} pose={noobPose} />
      {t >= BEATS.richWalkStart - 0.1 && (
        <Character position={richPos} rotationY={richRot} colors={RICH} expression={richExpr} pose={richPose} rich />
      )}
      {bag && <RobuxBag position={bag.pos} scale={bag.scale} spin={t >= SHOTS.mansion[0] ? -0.5 : 0.2} />}
    </>
  );
};
