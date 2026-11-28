import * as THREE from 'three';

export type Expression = 'neutral' | 'sad' | 'shocked' | 'happy' | 'smug';

const cache = new Map<Expression, THREE.CanvasTexture>();

// Classic blocky-avatar face drawn onto a transparent canvas, applied to a plane on the head's front.
export function faceTexture(expr: Expression): THREE.CanvasTexture {
  const hit = cache.get(expr);
  if (hit) return hit;
  const size = 512;
  const c = document.createElement('canvas');
  c.width = size;
  c.height = size;
  const g = c.getContext('2d')!;
  g.clearRect(0, 0, size, size);
  g.fillStyle = '#111';
  g.strokeStyle = '#111';
  g.lineCap = 'round';
  g.lineWidth = 22;

  const eye = (x: number, y: number, rx: number, ry: number) => {
    g.beginPath();
    g.ellipse(x, y, rx, ry, 0, 0, Math.PI * 2);
    g.fill();
  };

  switch (expr) {
    case 'neutral':
      eye(190, 200, 24, 44);
      eye(322, 200, 24, 44);
      g.beginPath();
      g.arc(256, 280, 95, 0.2 * Math.PI, 0.8 * Math.PI);
      g.stroke();
      break;
    case 'sad':
      eye(190, 215, 22, 38);
      eye(322, 215, 22, 38);
      // worried brows
      g.beginPath();
      g.moveTo(150, 150);
      g.lineTo(225, 125);
      g.moveTo(362, 150);
      g.lineTo(287, 125);
      g.stroke();
      // frown
      g.beginPath();
      g.arc(256, 410, 80, 1.2 * Math.PI, 1.8 * Math.PI);
      g.stroke();
      // tear
      g.fillStyle = '#4aa8ff';
      g.beginPath();
      g.ellipse(200, 290, 14, 24, 0, 0, Math.PI * 2);
      g.fill();
      break;
    case 'shocked':
      g.fillStyle = '#fff';
      eye(185, 200, 50, 60);
      eye(327, 200, 50, 60);
      g.lineWidth = 12;
      g.beginPath();
      g.ellipse(185, 200, 50, 60, 0, 0, Math.PI * 2);
      g.ellipse(327, 200, 50, 60, 0, 0, Math.PI * 2);
      g.stroke();
      g.fillStyle = '#111';
      eye(185, 205, 18, 22);
      eye(327, 205, 18, 22);
      eye(256, 370, 42, 52);
      break;
    case 'happy': {
      // happy closed eyes ^ ^
      g.beginPath();
      g.arc(190, 215, 40, 1.1 * Math.PI, 1.9 * Math.PI);
      g.moveTo(362, 215);
      g.arc(322, 215, 40, 1.1 * Math.PI, 1.9 * Math.PI);
      g.stroke();
      // big open grin
      g.beginPath();
      g.moveTo(140, 280);
      g.quadraticCurveTo(256, 300, 372, 280);
      g.quadraticCurveTo(256, 470, 140, 280);
      g.fill();
      g.fillStyle = '#e8465a';
      g.beginPath();
      g.ellipse(256, 380, 55, 30, 0, 0, Math.PI * 2);
      g.fill();
      // blush
      g.fillStyle = 'rgba(255,110,110,0.45)';
      eye(120, 290, 34, 20);
      eye(392, 290, 34, 20);
      break;
    }
    case 'smug':
      // eyes are covered by sunglasses; just a smirk
      g.beginPath();
      g.moveTo(200, 330);
      g.quadraticCurveTo(290, 360, 345, 300);
      g.stroke();
      break;
  }

  const tex = new THREE.CanvasTexture(c);
  tex.colorSpace = THREE.SRGBColorSpace;
  tex.anisotropy = 8;
  cache.set(expr, tex);
  return tex;
}

// Flat label texture (used for the Robux bag and mansion sign).
export function labelTexture(text: string, fg: string, bg: string | null, w = 512, h = 512, font = 'bold 300px "Arial Black", Arial'): THREE.CanvasTexture {
  const c = document.createElement('canvas');
  c.width = w;
  c.height = h;
  const g = c.getContext('2d')!;
  if (bg) {
    g.fillStyle = bg;
    g.fillRect(0, 0, w, h);
  }
  g.font = font;
  g.textAlign = 'center';
  g.textBaseline = 'middle';
  g.lineWidth = 18;
  g.strokeStyle = 'rgba(0,0,0,0.35)';
  g.strokeText(text, w / 2, h / 2);
  g.fillStyle = fg;
  g.fillText(text, w / 2, h / 2);
  const tex = new THREE.CanvasTexture(c);
  tex.colorSpace = THREE.SRGBColorSpace;
  return tex;
}
