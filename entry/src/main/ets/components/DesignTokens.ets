import curves from '@ohos.curves';

export const COLOR_PAPER: string = '#F5EFE2';
export const COLOR_PAPER_SOFT: string = '#FBF7EE';
export const COLOR_PAPER_DEEP: string = '#EAE1CD';
export const COLOR_INK: string = '#101C18';
export const COLOR_INK_MUTED: string = '#4E5B54';
export const COLOR_LINE: string = '#CDC2AA';
export const COLOR_CREAM: string = '#FBF7EE';
export const COLOR_FOREST: string = '#0C3A31';
export const COLOR_FOREST_DEEP: string = '#082C25';
export const COLOR_SIGNAL: string = '#BF3F14';
export const COLOR_SIGNAL_BRIGHT: string = '#FF8E5E';
export const COLOR_AMBER: string = '#8A5A12';

export function easeOut(): string {
  return curves.cubicBezier(0.22, 1, 0.36, 1);
}
