export const defaultScreenshotWidth = 1600;
export const defaultScreenshotHeight = 960;

export function resolveScreenshotDimensions(width?: number, height?: number) {
  return {
    width: width ?? defaultScreenshotWidth,
    height: height ?? defaultScreenshotHeight,
  };
}
