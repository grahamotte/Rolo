export const iconSize = 44;
export const rowPad = 10;
export const rowHeight = iconSize + rowPad * 2;
export const rowGap = 4;
export const panelPad = 10;
export const rowRadius = 14;
export const panelRadius = rowRadius + panelPad;
export const slideDuration = 160;
export const scrollStep = 140;

export type Window = { app: string; detail: string; color: string; glyph: string };

export const windows: Window[] = [
  { app: "Safari", detail: "rolo.party", color: "#0a84ff", glyph: "S" },
  { app: "Notes", detail: "Party supplies", color: "#ffb300", glyph: "N" },
  { app: "Terminal", detail: "~/Code/Rolo", color: "#2bb3b1", glyph: ">" },
  { app: "Music", detail: "Dance Mix", color: "#ff375f", glyph: "M" },
  { app: "Messages", detail: "Group chat", color: "#30c158", glyph: "M" },
  { app: "Calendar", detail: "Saturday", color: "#ff7a0a", glyph: "C" },
  { app: "Finder", detail: "Downloads", color: "#a24bd6", glyph: "F" },
];

export const rowScale = (offset: number) => Math.max(0.6, 1 - 0.12 * Math.abs(offset));

export const rowAlpha = (offset: number) => Math.max(0.4, 1 - 0.2 * Math.abs(offset));

export const wrap = (index: number, count: number) => ((index % count) + count) % count;

export const below = (count: number) => Math.floor((count - 1) / 2);

export const above = (count: number) => count - 1 - below(count);

export const offset = (index: number, selected: number, count: number) => {
  const distance = wrap(index - selected, count);
  return distance <= above(count) ? distance : distance - count;
};

export const height = (offset: number) => rowHeight * rowScale(offset);

export const panelHeight = (count: number) => {
  let total = panelPad * 2 + rowGap * (count - 1);
  for (let row = -below(count); row <= above(count); row++) total += height(row);
  return total;
};

export const centerY = (count: number) => {
  let y = panelPad + rowHeight / 2;
  for (let row = -below(count); row < 0; row++) y += height(row) + rowGap;
  return y;
};

export const y = (offset: number, count: number) => {
  let position = centerY(count);
  for (let row = 1; row <= offset; row++) position += (height(row - 1) + height(row)) / 2 + rowGap;
  for (let row = -1; row >= offset; row--) position -= (height(row + 1) + height(row)) / 2 + rowGap;
  return position;
};

export const top = (offset: number, count: number) => panelHeight(count) - y(offset, count);

export const selectedAt = (scroll: number, start: number, count: number) =>
  wrap(start - Math.floor(Math.max(0, scroll) / scrollStep), count);

export const wraps = (previous: number | undefined, next: number) =>
  previous === undefined || Math.abs(previous - next) > 1;
