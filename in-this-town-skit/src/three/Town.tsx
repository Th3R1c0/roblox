import React, {useMemo} from 'react';
import {RoundedBox} from '@react-three/drei';
import * as THREE from 'three';
import {labelTexture} from './faces';

// Deterministic PRNG so every rendered frame sees the same town.
function mulberry32(seed: number) {
  return () => {
    seed |= 0;
    seed = (seed + 0x6d2b79f5) | 0;
    let t = Math.imul(seed ^ (seed >>> 15), 1 | seed);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

const Box: React.FC<{
  size: [number, number, number];
  position: [number, number, number];
  color: string;
  rotationY?: number;
  roughness?: number;
  shadows?: boolean;
}> = ({size, position, color, rotationY = 0, roughness = 0.8, shadows = true}) => (
  <mesh position={position} rotation={[0, rotationY, 0]} castShadow={shadows} receiveShadow>
    <boxGeometry args={size} />
    <meshStandardMaterial color={color} roughness={roughness} />
  </mesh>
);

const BUILDING_COLORS = ['#f28b82', '#fbbc04', '#81c995', '#78d9ec', '#c58af9', '#ff9e5e', '#f6aea9', '#a7c7ff'];

const House: React.FC<{x: number; z: number; w: number; h: number; d: number; color: string; facing: 1 | -1}> = ({
  x,
  z,
  w,
  h,
  d,
  color,
  facing,
}) => {
  const front = z + (facing * d) / 2 + facing * 0.06;
  const rows = Math.max(1, Math.floor((h - 2) / 3));
  const cols = Math.max(1, Math.floor(w / 3));
  return (
    <group>
      <Box size={[w, h, d]} position={[x, h / 2, z]} color={color} />
      {/* roof trim */}
      <Box size={[w + 0.6, 0.6, d + 0.6]} position={[x, h + 0.3, z]} color="#5b4b5a" />
      {/* door */}
      <Box size={[1.6, 2.8, 0.15]} position={[x, 1.4, front]} color="#6b3f22" shadows={false} />
      {/* windows */}
      {Array.from({length: rows}).map((_, r) =>
        Array.from({length: cols}).map((__, c) => {
          const wx = x - w / 2 + (c + 0.5) * (w / cols);
          const wy = 3.6 + r * 3;
          if (r === 0 && Math.abs(wx - x) < 1.6) return null; // leave room for the door
          return <Box key={`${r}-${c}`} size={[1.4, 1.4, 0.12]} position={[wx, wy, front]} color="#cfeeff" roughness={0.15} shadows={false} />;
        }),
      )}
    </group>
  );
};

const Tree: React.FC<{x: number; z: number; s: number}> = ({x, z, s}) => (
  <group position={[x, 0, z]} scale={s}>
    <Box size={[0.8, 3, 0.8]} position={[0, 1.5, 0]} color="#7a4a2a" />
    <Box size={[3, 2.4, 3]} position={[0, 4, 0]} color="#3fae4f" />
    <Box size={[2, 1.4, 2]} position={[0, 5.7, 0]} color="#4cc35d" />
  </group>
);

const Cloud: React.FC<{x: number; y: number; z: number; s: number}> = ({x, y, z, s}) => (
  <group position={[x, y, z]} scale={s}>
    <mesh>
      <boxGeometry args={[8, 2, 4]} />
      <meshBasicMaterial color="#ffffff" />
    </mesh>
    <mesh position={[1, 1.4, 0]}>
      <boxGeometry args={[4.5, 2, 3.4]} />
      <meshBasicMaterial color="#ffffff" />
    </mesh>
  </group>
);

export const Mansion: React.FC<{x: number; z: number}> = ({x, z}) => {
  const sign = useMemo(() => labelTexture('MANSION #4', '#f6c428', '#2b1d10', 1024, 256, 'bold 130px "Arial Black", Arial'), []);
  const W = 22; // along z
  const H = 11;
  const D = 14; // along x
  const front = x - D / 2; // faces -x
  return (
    <group>
      <Box size={[D, H, W]} position={[x, H / 2, z]} color="#fbf7ef" roughness={0.6} />
      {/* second-floor wings */}
      <Box size={[D - 2, 4, W - 6]} position={[x + 1, H + 2, z]} color="#fbf7ef" roughness={0.6} />
      {/* gold roofs */}
      <Box size={[D + 1, 0.8, W + 1]} position={[x, H + 0.4, z]} color="#f6c428" roughness={0.35} />
      <Box size={[D - 1, 0.8, W - 5]} position={[x + 1, H + 4.4, z]} color="#f6c428" roughness={0.35} />
      {/* columns */}
      {[-8, -4.5, 4.5, 8].map((dz) => (
        <mesh key={dz} position={[front - 1.6, H / 2, z + dz]} castShadow>
          <cylinderGeometry args={[0.55, 0.55, H, 16]} />
          <meshStandardMaterial color="#ffffff" roughness={0.5} />
        </mesh>
      ))}
      <Box size={[3.4, 0.8, W]} position={[front - 1.6, H + 0.4, z]} color="#f6c428" roughness={0.35} />
      {/* steps */}
      <Box size={[3, 0.4, 8]} position={[front - 1.5, 0.2, z]} color="#e6e1d6" />
      <Box size={[2, 0.8, 7]} position={[front - 1, 0.4, z]} color="#e6e1d6" />
      {/* big double door */}
      <Box size={[0.2, 5, 4]} position={[front - 0.05, 2.9, z]} color="#7a2e1f" shadows={false} />
      <Box size={[0.25, 0.4, 0.4]} position={[front - 0.2, 2.9, z + 0.5]} color="#f6c428" shadows={false} />
      <Box size={[0.25, 0.4, 0.4]} position={[front - 0.2, 2.9, z - 0.5]} color="#f6c428" shadows={false} />
      {/* windows */}
      {[-8, -4.5, 4.5, 8].map((dz) =>
        [3.2, 7.4].map((wy) => (
          <Box key={`${dz}-${wy}`} size={[0.15, 2.2, 1.8]} position={[front - 0.05, wy, z + dz]} color="#bfe8ff" roughness={0.1} shadows={false} />
        )),
      )}
      {/* sign over the door */}
      <mesh position={[front - 0.12, 7.6, z]} rotation={[0, -Math.PI / 2, 0]}>
        <planeGeometry args={[6, 1.5]} />
        <meshBasicMaterial map={sign} toneMapped={false} />
      </mesh>
      {/* gold fence posts lining the path */}
      {Array.from({length: 6}).map((_, i) => (
        <React.Fragment key={i}>
          <Box size={[0.4, 1.6, 0.4]} position={[front - 4 - i * 3, 0.8, z - 4.5]} color="#f6c428" roughness={0.35} />
          <Box size={[0.4, 1.6, 0.4]} position={[front - 4 - i * 3, 0.8, z + 4.5]} color="#f6c428" roughness={0.35} />
        </React.Fragment>
      ))}
    </group>
  );
};

export const RobuxBag: React.FC<{position: [number, number, number]; scale?: number; spin?: number}> = ({position, scale = 1, spin = 0}) => {
  const label = useMemo(() => labelTexture('R$', '#ffffff', null, 512, 512, 'bold 260px "Arial Black", Arial'), []);
  return (
    <group position={position} scale={scale} rotation={[0, spin, 0]}>
      <mesh castShadow scale={[1.15, 1.05, 1.1]}>
        <sphereGeometry args={[1.3, 32, 24]} />
        <meshStandardMaterial color="#2fa84f" roughness={0.75} />
      </mesh>
      {/* neck + tie */}
      <mesh position={[0, 1.45, 0]} castShadow>
        <cylinderGeometry args={[0.38, 0.6, 0.6, 20]} />
        <meshStandardMaterial color="#2fa84f" roughness={0.75} />
      </mesh>
      <mesh position={[0, 1.25, 0]} rotation={[Math.PI / 2, 0, 0]}>
        <torusGeometry args={[0.55, 0.1, 10, 24]} />
        <meshStandardMaterial color="#f6c428" roughness={0.3} />
      </mesh>
      <mesh position={[0, 1.95, 0]} castShadow>
        <sphereGeometry args={[0.42, 16, 12]} />
        <meshStandardMaterial color="#2fa84f" roughness={0.75} />
      </mesh>
      {/* R$ badge on the front */}
      <mesh position={[0, 0, 1.44]}>
        <circleGeometry args={[0.85, 32]} />
        <meshStandardMaterial color="#f6c428" roughness={0.35} />
      </mesh>
      <mesh position={[0, 0.02, 1.46]}>
        <planeGeometry args={[1.5, 1.5]} />
        <meshBasicMaterial map={label} transparent toneMapped={false} depthWrite={false} />
      </mesh>
    </group>
  );
};

// Static street: road along the x axis, sidewalk + houses behind (z<0), more houses across (z>0).
export const Town: React.FC = () => {
  const {houses, trees, clouds} = useMemo(() => {
    const rnd = mulberry32(7);
    const houses: {x: number; z: number; w: number; h: number; d: number; color: string; facing: 1 | -1}[] = [];
    // back row (behind the curb), stop before the mansion lot
    for (let x = -60; x < 26; ) {
      const w = 7 + Math.floor(rnd() * 4);
      const h = 6 + Math.floor(rnd() * 3) * 3;
      houses.push({x: x + w / 2, z: -15, w, h, d: 8, color: BUILDING_COLORS[Math.floor(rnd() * BUILDING_COLORS.length)], facing: 1});
      x += w + 2 + Math.floor(rnd() * 3);
    }
    // front row (across the street)
    for (let x = -60; x < 26; ) {
      const w = 7 + Math.floor(rnd() * 4);
      const h = 6 + Math.floor(rnd() * 3) * 3;
      houses.push({x: x + w / 2, z: 15, w, h, d: 8, color: BUILDING_COLORS[Math.floor(rnd() * BUILDING_COLORS.length)], facing: -1});
      x += w + 2 + Math.floor(rnd() * 3);
    }
    const trees: {x: number; z: number; s: number}[] = [];
    for (let x = -56; x < 24; x += 9 + Math.floor(rnd() * 4)) {
      trees.push({x, z: -9.5, s: 0.8 + rnd() * 0.3});
      trees.push({x: x + 4, z: 9.5, s: 0.8 + rnd() * 0.3});
    }
    const clouds: {x: number; y: number; z: number; s: number}[] = [];
    for (let i = 0; i < 14; i++) {
      clouds.push({x: -80 + rnd() * 180, y: 32 + rnd() * 16, z: -70 + rnd() * 140, s: 1 + rnd() * 1.4});
    }
    return {houses, trees, clouds};
  }, []);

  const roadMarks = useMemo(() => Array.from({length: 19}, (_, i) => -60 + i * 5), []);

  return (
    <group>
      {/* grass */}
      <mesh rotation={[-Math.PI / 2, 0, 0]} position={[0, -0.02, 0]} receiveShadow>
        <planeGeometry args={[400, 400]} />
        <meshStandardMaterial color="#6cc24a" roughness={1} />
      </mesh>
      {/* road */}
      <mesh rotation={[-Math.PI / 2, 0, 0]} position={[-64, 0, 0]} receiveShadow>
        <planeGeometry args={[200, 8]} />
        <meshStandardMaterial color="#4a4d55" roughness={0.95} />
      </mesh>
      {roadMarks.map((x) => (
        <mesh key={x} rotation={[-Math.PI / 2, 0, 0]} position={[x, 0.01, 0]}>
          <planeGeometry args={[2.4, 0.3]} />
          <meshStandardMaterial color="#f3d36b" roughness={0.8} />
        </mesh>
      ))}
      {/* sidewalks (raised curb) */}
      <Box size={[200, 0.4, 5]} position={[-74, 0.2, -6.5]} color="#c9c6c0" />
      <Box size={[200, 0.4, 5]} position={[-74, 0.2, 6.5]} color="#c9c6c0" />
      {houses.map((h, i) => (
        <House key={i} {...h} />
      ))}
      {trees.map((t, i) => (
        <Tree key={i} {...t} />
      ))}
      {clouds.map((c, i) => (
        <Cloud key={i} {...c} />
      ))}
      <Mansion x={44} z={0} />
    </group>
  );
};

export const SKY = new THREE.Color('#8fd3ff');
