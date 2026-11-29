import React from 'react';
import {Composition} from 'remotion';
import {Skit} from './Skit';
import {Episode, EP_FPS, EP_FRAMES} from './Episode';
import {Ep01v3, V3_FPS, V3_FRAMES} from './Ep01v3';
import {Ep01v4, V4_FRAMES} from './Ep01v4';
import {Ep01v5, V5_FRAMES} from './Ep01v5';
import {DURATION_FRAMES, FPS, HEIGHT, WIDTH} from './timeline';

export const RemotionRoot: React.FC = () => (
  <>
    <Composition id="Skit" component={Skit} durationInFrames={DURATION_FRAMES} fps={FPS} width={WIDTH} height={HEIGHT} />
    <Composition id="Ep01" component={Episode} durationInFrames={EP_FRAMES} fps={EP_FPS} width={1080} height={1920} />
    <Composition id="Ep01v3" component={Ep01v3} durationInFrames={V3_FRAMES} fps={V3_FPS} width={1080} height={1920} />
    <Composition id="Ep01v4" component={Ep01v4} durationInFrames={V4_FRAMES} fps={V3_FPS} width={1080} height={1920} />
    <Composition id="Ep01v5" component={Ep01v5} durationInFrames={V5_FRAMES} fps={V3_FPS} width={1080} height={1920} />
  </>
);
