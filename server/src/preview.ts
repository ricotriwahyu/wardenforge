import { crc32, deflateSync } from "node:zlib";
import type { PreviewShape } from "./engine.ts";

type Point = [number, number];

function hull(points: Point[]): Point[] {
  const sorted = [...points].sort((a, b) => a[0] - b[0] || a[1] - b[1]);
  const cross = (o: Point, a: Point, b: Point) => (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0]);
  const half = (input: Point[]) => {
    const out: Point[] = [];
    for (const p of input) {
      while (out.length >= 2 && cross(out.at(-2)!, out.at(-1)!, p) <= 0) out.pop();
      out.push(p);
    }
    out.pop();
    return out;
  };
  return [...half(sorted), ...half(sorted.reverse())];
}

function chunk(type: string, data: Buffer): Buffer {
  const body = Buffer.concat([Buffer.from(type, "ascii"), data]);
  const out = Buffer.alloc(body.length + 8);
  out.writeUInt32BE(data.length, 0);
  body.copy(out, 4);
  out.writeUInt32BE(crc32(body), body.length + 4);
  return out;
}

export function encodePng(width: number, height: number, rgb: Uint8Array): Buffer {
  const header = Buffer.alloc(13);
  header.writeUInt32BE(width, 0);
  header.writeUInt32BE(height, 4);
  header.set([8, 2, 0, 0, 0], 8);
  const raw = Buffer.alloc((width * 3 + 1) * height);
  for (let y = 0; y < height; y++) raw.set(rgb.subarray(y * width * 3, (y + 1) * width * 3), y * (width * 3 + 1) + 1);
  return Buffer.concat([
    Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]),
    chunk("IHDR", header),
    chunk("IDAT", deflateSync(raw)),
    chunk("IEND", Buffer.alloc(0)),
  ]);
}

export interface Preview {
  png: Buffer;
  bounds: [number, number, number, number];
  studsPerPixel: number;
}

/**
 * Plan view from above: north (-Z) is up, higher parts are drawn later and brighter.
 * Targets are magenta squares, spawn is a green square, grid lines are 10 studs apart.
 */
export function renderPlan(shapes: PreviewShape[], marks: { x: number; z: number; spawn?: boolean }[], longest = 900): Preview {
  if (shapes.length === 0) throw new Error("the map has no visible parts");
  let x0 = Infinity, z0 = Infinity, x1 = -Infinity, z1 = -Infinity;
  for (const shape of shapes) {
    for (const [x, z] of shape.points) {
      x0 = Math.min(x0, x); x1 = Math.max(x1, x);
      z0 = Math.min(z0, z); z1 = Math.max(z1, z);
    }
  }
  const scale = longest / Math.max(x1 - x0, z1 - z0, 1);
  const width = Math.max(1, Math.ceil((x1 - x0) * scale));
  const height = Math.max(1, Math.ceil((z1 - z0) * scale));
  const rgb = new Uint8Array(width * height * 3).fill(18);
  const put = (x: number, y: number, c: readonly number[], mix = 1) => {
    if (x < 0 || y < 0 || x >= width || y >= height) return;
    const i = (y * width + x) * 3;
    for (let k = 0; k < 3; k++) rgb[i + k] = Math.round(rgb[i + k]! * (1 - mix) + c[k]! * mix);
  };

  for (const shape of [...shapes].sort((a, b) => a.top - b.top)) {
    const polygon = hull(shape.points).map(([x, z]): Point => [(x - x0) * scale, (z - z0) * scale]);
    // Night palettes are dark on purpose; the plan is brightened so it can be read.
    const light = 1.5 + Math.min(Math.max(shape.top, 0), 20) * 0.045;
    const color = [1, 3, 5].map((i) => Math.min(255, parseInt(shape.color.slice(i, i + 2), 16) * light + 14));
    const ys = polygon.map((p) => p[1]);
    for (let y = Math.max(0, Math.floor(Math.min(...ys))); y <= Math.min(height - 1, Math.max(...ys)); y++) {
      const hits: number[] = [];
      polygon.forEach((a, i) => {
        const b = polygon[(i + 1) % polygon.length]!;
        const at = y + 0.5;
        if (a[1] <= at !== b[1] <= at) hits.push(a[0] + ((at - a[1]) / (b[1] - a[1])) * (b[0] - a[0]));
      });
      if (hits.length < 2) continue;
      const from = Math.min(...hits), to = Math.max(...hits);
      for (let x = Math.floor(from); x <= to; x++) {
        const edge = x - from < 1 || to - x < 1;
        put(x, y, edge ? color.map((c) => c * 0.6) : color);
      }
    }
  }
  for (let g = Math.ceil(x0 / 10) * 10; g <= x1; g += 10)
    for (let y = 0; y < height; y++) put(Math.round((g - x0) * scale), y, [255, 255, 255], g === 0 ? 0.35 : 0.08);
  for (let g = Math.ceil(z0 / 10) * 10; g <= z1; g += 10)
    for (let x = 0; x < width; x++) put(x, Math.round((g - z0) * scale), [255, 255, 255], g === 0 ? 0.35 : 0.08);
  for (const mark of marks) {
    const cx = Math.round((mark.x - x0) * scale), cy = Math.round((mark.z - z0) * scale);
    for (let dx = -4; dx <= 4; dx++)
      for (let dy = -4; dy <= 4; dy++) put(cx + dx, cy + dy, mark.spawn ? [70, 255, 90] : [255, 60, 220]);
  }
  return { png: encodePng(width, height, rgb), bounds: [x0, z0, x1, z1], studsPerPixel: 1 / scale };
}
