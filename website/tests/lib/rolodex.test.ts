import {
  above,
  below,
  centerY,
  height,
  offset,
  panelHeight,
  panelPad,
  rowAlpha,
  rowGap,
  rowHeight,
  rowScale,
  scrollStep,
  selectedAt,
  top,
  windows,
  wrap,
  wraps,
  y,
} from "../../src/lib/rolodex";
import { describe, expect, test } from "vitest";

describe("rowHeight", () => {
  test("fits the icon and its padding", () => {
    expect(rowHeight).toBe(64);
  });
});

describe("rowScale", () => {
  test("shrinks rows away from the center down to a floor", () => {
    expect(rowScale(0)).toBe(1);
    expect(rowScale(1)).toBeCloseTo(0.88);
    expect(rowScale(-2)).toBeCloseTo(0.76);
    expect(rowScale(5)).toBe(0.6);
  });
});

describe("rowAlpha", () => {
  test("fades rows away from the center down to a floor", () => {
    expect(rowAlpha(0)).toBe(1);
    expect(rowAlpha(-1)).toBeCloseTo(0.8);
    expect(rowAlpha(2)).toBeCloseTo(0.6);
    expect(rowAlpha(4)).toBe(0.4);
  });
});

describe("wrap", () => {
  test("keeps indexes inside the list in both directions", () => {
    expect(wrap(7, 7)).toBe(0);
    expect(wrap(-1, 7)).toBe(6);
    expect(wrap(-15, 7)).toBe(6);
    expect(wrap(3, 7)).toBe(3);
  });
});

describe("below and above", () => {
  test("split an odd list evenly", () => {
    expect(below(7)).toBe(3);
    expect(above(7)).toBe(3);
  });

  test("put the extra row of an even list above", () => {
    expect(below(4)).toBe(1);
    expect(above(4)).toBe(2);
  });

  test("leave a single window alone in the center", () => {
    expect(below(1)).toBe(0);
    expect(above(1)).toBe(0);
  });
});

describe("offset", () => {
  test("puts next windows above the center and earlier ones below", () => {
    expect(offset(2, 2, 7)).toBe(0);
    expect(offset(3, 2, 7)).toBe(1);
    expect(offset(1, 2, 7)).toBe(-1);
  });

  test("wraps around the cyclic list", () => {
    expect(offset(6, 0, 7)).toBe(-1);
    expect(offset(3, 0, 7)).toBe(3);
    expect(offset(4, 0, 7)).toBe(-3);
  });

  test("gives every row of an even list its own place", () => {
    expect([0, 1, 2, 3].map((index) => offset(index, 0, 4))).toEqual([0, 1, 2, -1]);
  });
});

describe("height", () => {
  test("scales the row height", () => {
    expect(height(0)).toBe(64);
    expect(height(1)).toBeCloseTo(56.32);
  });
});

describe("panelHeight", () => {
  test("adds every row, the gaps, and the padding", () => {
    expect(panelHeight(1)).toBe(rowHeight + panelPad * 2);
    expect(panelHeight(3)).toBeCloseTo(panelPad * 2 + rowHeight + height(1) * 2 + rowGap * 2);
  });
});

describe("centerY", () => {
  test("sits above the rows below the center", () => {
    expect(centerY(1)).toBe(panelPad + rowHeight / 2);
    expect(centerY(3)).toBeCloseTo(panelPad + height(-1) + rowGap + rowHeight / 2);
  });
});

describe("y", () => {
  test("places the center row at the center", () => {
    expect(y(0, 7)).toBe(centerY(7));
  });

  test("steps half of each neighboring row plus the gap", () => {
    expect(y(1, 7) - y(0, 7)).toBeCloseTo((height(0) + height(1)) / 2 + rowGap);
    expect(y(0, 7) - y(-2, 7)).toBeCloseTo((height(0) + height(-1)) / 2 + (height(-1) + height(-2)) / 2 + rowGap * 2);
  });

  test("keeps the outermost rows inside the panel", () => {
    expect(y(-3, 7) - height(-3) / 2).toBeCloseTo(panelPad);
    expect(y(3, 7) + height(3) / 2).toBeCloseTo(panelHeight(7) - panelPad);
  });
});

describe("top", () => {
  test("flips the bottom-up layout for the page", () => {
    expect(top(0, 7)).toBeCloseTo(panelHeight(7) / 2);
    expect(top(3, 7)).toBeLessThan(top(0, 7));
    expect(top(-3, 7)).toBeGreaterThan(top(0, 7));
  });
});

describe("selectedAt", () => {
  test("starts on the start window", () => {
    expect(selectedAt(0, 2, 7)).toBe(2);
    expect(selectedAt(scrollStep - 1, 2, 7)).toBe(2);
  });

  test("rolls back one window per scroll step and wraps", () => {
    expect(selectedAt(scrollStep, 2, 7)).toBe(1);
    expect(selectedAt(scrollStep * 3, 2, 7)).toBe(6);
    expect(selectedAt(scrollStep * 7, 2, 7)).toBe(2);
  });

  test("ignores overscroll above the page", () => {
    expect(selectedAt(-400, 2, 7)).toBe(2);
  });
});

describe("wraps", () => {
  test("slides a row moving to a neighboring place", () => {
    expect(wraps(0, 1)).toBe(false);
    expect(wraps(-3, -2)).toBe(false);
  });

  test("jumps a row crossing from one end to the other or shown for the first time", () => {
    expect(wraps(-3, 3)).toBe(true);
    expect(wraps(undefined, 0)).toBe(true);
  });
});

describe("windows", () => {
  test("fills the list with distinct, labeled windows", () => {
    expect(windows.length).toBe(7);
    expect(new Set(windows.map((window) => window.color)).size).toBe(windows.length);
    for (const window of windows) {
      expect(window.app).not.toBe("");
      expect(window.glyph).toHaveLength(1);
    }
  });
});
