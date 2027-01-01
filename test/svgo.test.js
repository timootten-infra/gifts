import assert from 'node:assert/strict';
import test from 'node:test';
import { optimize } from 'svgo';

// SVGO 4.1.0 uses older selector libraries by default. Exercise its adapter
// with the security overrides even when the site only builds raster images.
test('SVGO applies SVG styles only to matching elements', () => {
  const { data } = optimize(`
    <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 30 10">
      <style>
        g > rect.icon[data-color="primary"] { fill: red }
        rect + circle { fill: blue }
      </style>
      <g>
        <rect class="icon" data-color="primary" width="10" height="10"/>
        <circle cx="15" cy="5" r="3"/>
        <rect class="icon" data-color="secondary" x="20" width="10" height="10"/>
      </g>
    </svg>`, { plugins: ['inlineStyles', 'convertStyleToAttrs'] });

  const shapes = data.match(/<(?:rect|circle)\b[^>]*>/g);
  assert.equal(shapes.length, 3);
  assert.match(shapes[0], /fill="red"/);
  assert.match(shapes[1], /fill="blue"/);
  assert.doesNotMatch(shapes[2], /fill=/);
});
