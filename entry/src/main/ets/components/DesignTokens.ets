import curves from '@ohos.curves';

export const COLOR_PAPER: string = '#F3F0E9';
export const COLOR_PAPER_DEEP: string = '#EAE5DA';
export const COLOR_INK: string = '#1D1B18';
export const COLOR_INK_MUTED: string = '#6B655C';
export const COLOR_LINE: string = '#D8D2C6';
export const COLOR_RUST: string = '#C2542D';
export const COLOR_MOSS: string = '#4A6B57';
export const COLOR_OCHRE: string = '#B98B3E';

export function easeOut(): string {
  return curves.cubicBezier(0.22, 1, 0.36, 1);
}
