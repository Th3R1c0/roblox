import React from 'react';
import {AbsoluteFill, Html5Audio, Sequence, staticFile} from 'remotion';
import {ThreeCanvas} from '@remotion/three';
import * as THREE from 'three';
import {Scene} from './three/Scene';
import {Captions} from './Captions';
import {Overlays} from './Overlays';
import {HEIGHT, SFX, VO_LINES, WIDTH, sec} from './timeline';

export const Skit: React.FC = () => {
  return (
    <AbsoluteFill style={{backgroundColor: '#8fd3ff'}}>
      <ThreeCanvas
        width={WIDTH}
        height={HEIGHT}
        shadows
        gl={{antialias: true, toneMapping: THREE.ACESFilmicToneMapping, preserveDrawingBuffer: true}}
        camera={{fov: 55, position: [0, 5, 10]}}
      >
        <Scene />
      </ThreeCanvas>
      <Overlays />
      <Captions />

      <Html5Audio src={staticFile('sfx/music.wav')} volume={0.45} />
      {VO_LINES.map((l) => (
        <Sequence key={l.id} from={sec(l.start)} layout="none">
          <Html5Audio src={staticFile(`vo/${l.id}.wav`)} volume={0.8} />
        </Sequence>
      ))}
      <Sequence from={sec(SFX.ching)} layout="none">
        <Html5Audio src={staticFile('sfx/ching.wav')} volume={0.8} />
      </Sequence>
      <Sequence from={sec(SFX.boing)} layout="none">
        <Html5Audio src={staticFile('sfx/boing.wav')} volume={0.6} />
      </Sequence>
    </AbsoluteFill>
  );
};
