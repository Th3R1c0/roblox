import React, {useMemo} from 'react';
import {RoundedBox} from '@react-three/drei';
import {Expression, faceTexture} from './faces';

export type CharacterColors = {
  skin: string;
  torso: string;
  legs: string;
  arms?: string; // defaults to skin (classic look)
};

export type Pose = {
  walkPhase?: number; // radians, advances while walking
  walk?: number; // 0..1 how much walk swing
  sit?: number; // 0..1 legs rotate forward
  wave?: number; // 0..1 right arm raised waving
  wavePhase?: number;
  holdOut?: number; // 0..1 right arm straight forward
  armsUp?: number; // 0..1 both arms up (celebrate)
  headPitch?: number; // radians (+ = look down)
  headYaw?: number; // radians
};

type Props = {
  position: [number, number, number];
  rotationY?: number;
  colors: CharacterColors;
  expression: Expression;
  pose?: Pose;
  rich?: boolean;
  scale?: number;
};

const lerp = (a: number, b: number, t: number) => a + (b - a) * t;

const Part: React.FC<{
  size: [number, number, number];
  color: string;
  position?: [number, number, number];
  radius?: number;
}> = ({size, color, position, radius = 0.08}) => (
  <RoundedBox args={size} radius={radius} smoothness={3} position={position} castShadow receiveShadow>
    <meshStandardMaterial color={color} roughness={0.55} />
  </RoundedBox>
);

const GOLD = '#f6c428';

// A classic R6-style blocky avatar. Feet sit at y=0; total height ~5.2 units.
export const Character: React.FC<Props> = ({position, rotationY = 0, colors, expression, pose = {}, rich, scale = 1}) => {
  const {
    walkPhase = 0,
    walk = 0,
    sit = 0,
    wave = 0,
    wavePhase = 0,
    holdOut = 0,
    armsUp = 0,
    headPitch = 0,
    headYaw = 0,
  } = pose;
  const arms = colors.arms ?? colors.skin;
  const face = useMemo(() => faceTexture(expression), [expression]);

  const swing = Math.sin(walkPhase) * 0.75 * walk;

  // Legs: walking swing, blended toward a seated pose (rotated forward 90deg).
  const legL = lerp(swing, -Math.PI / 2, sit);
  const legR = lerp(-swing, -Math.PI / 2, sit);

  // Arms (x-rotation swings forward/back; z-rotation lifts sideways).
  let armLx = -swing * (1 - armsUp);
  let armRx = swing * (1 - wave) * (1 - holdOut) * (1 - armsUp);
  armRx = lerp(armRx, -Math.PI / 2, holdOut);
  // Seated: arms rest slightly forward on knees.
  armLx = lerp(armLx, -0.5, sit * (1 - armsUp));
  armRx = lerp(armRx, -0.5, sit * (1 - holdOut) * (1 - wave) * (1 - armsUp));
  const armLz = lerp(0, 2.75, armsUp) + Math.sin(wavePhase) * 0.15 * armsUp;
  const armRz = lerp(0, -2.6, Math.max(wave, armsUp)) + Math.sin(wavePhase) * 0.35 * wave;

  return (
    <group position={position} rotation={[0, rotationY, 0]} scale={scale}>
      {/* Legs (pivot at hip, y=2) */}
      <group position={[0.5, 2, 0]} rotation={[legL, 0, 0]}>
        <Part size={[0.98, 2, 0.98]} color={colors.legs} position={[0, -1, 0]} />
      </group>
      <group position={[-0.5, 2, 0]} rotation={[legR, 0, 0]}>
        <Part size={[0.98, 2, 0.98]} color={colors.legs} position={[0, -1, 0]} />
      </group>

      {/* Torso */}
      <Part size={[2, 2, 1]} color={colors.torso} position={[0, 3, 0]} />
      {rich && (
        <>
          {/* gold chain + big medallion */}
          <mesh position={[0, 3.98, 0.52]} rotation={[0, 0, Math.PI]} castShadow>
            <torusGeometry args={[0.6, 0.07, 10, 32, Math.PI]} />
            <meshStandardMaterial color={GOLD} roughness={0.3} metalness={0.25} />
          </mesh>
          <mesh position={[0, 3.3, 0.55]} rotation={[Math.PI / 2, 0, 0]} castShadow>
            <cylinderGeometry args={[0.26, 0.26, 0.08, 24]} />
            <meshStandardMaterial color={GOLD} roughness={0.3} metalness={0.25} />
          </mesh>
        </>
      )}

      {/* Arms (pivot at shoulder, y=3.6) */}
      <group position={[1.5, 3.6, 0]} rotation={[armLx, 0, armLz]}>
        <Part size={[0.98, 2, 0.98]} color={arms} position={[0, -0.6, 0]} />
      </group>
      <group position={[-1.5, 3.6, 0]} rotation={[armRx, 0, armRz]}>
        <Part size={[0.98, 2, 0.98]} color={arms} position={[0, -0.6, 0]} />
      </group>

      {/* Head */}
      <group position={[0, 4.05, 0]} rotation={[headPitch, headYaw, 0]}>
        <Part size={[1.25, 1.2, 1.2]} color={colors.skin} position={[0, 0.62, 0]} radius={0.28} />
        {/* face decal */}
        <mesh position={[0, 0.62, 0.605]}>
          <planeGeometry args={[1.05, 1.05]} />
          <meshBasicMaterial map={face} transparent depthWrite={false} toneMapped={false} />
        </mesh>
        {rich && (
          <>
            {/* sunglasses */}
            <mesh position={[0.25, 0.78, 0.63]}>
              <boxGeometry args={[0.42, 0.26, 0.05]} />
              <meshStandardMaterial color="#0b0b0b" roughness={0.15} />
            </mesh>
            <mesh position={[-0.25, 0.78, 0.63]}>
              <boxGeometry args={[0.42, 0.26, 0.05]} />
              <meshStandardMaterial color="#0b0b0b" roughness={0.15} />
            </mesh>
            <mesh position={[0, 0.82, 0.63]}>
              <boxGeometry args={[1.15, 0.06, 0.05]} />
              <meshStandardMaterial color="#0b0b0b" />
            </mesh>
            {/* crown */}
            <group position={[0, 1.27, 0]}>
              <mesh castShadow>
                <cylinderGeometry args={[0.55, 0.55, 0.28, 8, 1, true]} />
                <meshStandardMaterial color={GOLD} roughness={0.3} metalness={0.25} side={2} />
              </mesh>
              {Array.from({length: 8}).map((_, i) => {
                const a = (i / 8) * Math.PI * 2;
                return (
                  <mesh key={i} position={[Math.sin(a) * 0.5, 0.25, Math.cos(a) * 0.5]} castShadow>
                    <coneGeometry args={[0.11, 0.26, 4]} />
                    <meshStandardMaterial color={GOLD} roughness={0.3} metalness={0.25} />
                  </mesh>
                );
              })}
              <mesh position={[0, 0.02, 0.55]}>
                <sphereGeometry args={[0.09, 12, 12]} />
                <meshStandardMaterial color="#e02a4a" roughness={0.2} />
              </mesh>
            </group>
          </>
        )}
      </group>
    </group>
  );
};
